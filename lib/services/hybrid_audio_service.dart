import 'dart:async';
import 'dart:io';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

import '../data/models/shloka_model.dart';
import 'catalog_service.dart';

class ShlokaAudioCacheManager extends CacheManager {
  static const String cacheKey = 'shloka_audio_cache';

  static final ShlokaAudioCacheManager instance = ShlokaAudioCacheManager._();

  ShlokaAudioCacheManager._()
      : super(
          Config(
            cacheKey,
            stalePeriod: const Duration(days: 60),
            maxNrOfCacheObjects: 100,
          ),
        );
}

enum PlaybackMode { none, asset, cachedR2, ttsFallback }

class AudioPlaybackSnapshot {
  final bool isPlaying;
  final bool isLoading;
  final Duration position;
  final Duration duration;
  final double speed;
  final PlaybackMode mode;
  final int? activeOrderIndex;
  final String activeLang;

  const AudioPlaybackSnapshot({
    this.isPlaying = false,
    this.isLoading = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.speed = 1.0,
    this.mode = PlaybackMode.none,
    this.activeOrderIndex,
    this.activeLang = 'en',
  });

  double get progress {
    if (duration.inMilliseconds <= 0) return 0.0;
    return (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
  }

  AudioPlaybackSnapshot copyWith({
    bool? isPlaying,
    bool? isLoading,
    Duration? position,
    Duration? duration,
    double? speed,
    PlaybackMode? mode,
    int? activeOrderIndex,
    String? activeLang,
  }) {
    return AudioPlaybackSnapshot(
      isPlaying: isPlaying ?? this.isPlaying,
      isLoading: isLoading ?? this.isLoading,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      speed: speed ?? this.speed,
      mode: mode ?? this.mode,
      activeOrderIndex: activeOrderIndex ?? this.activeOrderIndex,
      activeLang: activeLang ?? this.activeLang,
    );
  }
}

class HybridAudioService {
  final CatalogService _catalogService;
  final AudioPlayer _player = AudioPlayer();
  final FlutterTts _tts = FlutterTts();
  final ShlokaAudioCacheManager _cacheManager = ShlokaAudioCacheManager.instance;

  final ValueNotifier<AudioPlaybackSnapshot> stateNotifier =
      ValueNotifier<AudioPlaybackSnapshot>(const AudioPlaybackSnapshot());

  final StreamController<int> _completedController =
      StreamController<int>.broadcast();

  Stream<int> get onShlokaCompleted => _completedController.stream;

  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration?>? _durationSub;
  StreamSubscription<PlayerState>? _playerStateSub;

  double _playbackSpeed = 1.0;
  int _playGeneration = 0;

  HybridAudioService(this._catalogService);

  AudioPlaybackSnapshot get state => stateNotifier.value;

  Future<void> init({double initialSpeed = 1.0}) async {
    _playbackSpeed = initialSpeed;
    stateNotifier.value = state.copyWith(speed: initialSpeed);

    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.speech());

    // Pause cleanly on phone calls / navigation alerts.
    session.interruptionEventStream.listen((event) {
      if (event.begin) {
        pause();
      }
    });

    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
    _tts.setCompletionHandler(() {
      if (state.mode == PlaybackMode.ttsFallback && state.isPlaying) {
        final completedOrder = state.activeOrderIndex;
        stateNotifier.value = state.copyWith(
          isPlaying: false,
          position: state.duration,
        );
        if (completedOrder != null) {
          _completedController.add(completedOrder);
        }
      }
    });

    _positionSub = _player.positionStream.listen((pos) {
      if (state.mode == PlaybackMode.asset ||
          state.mode == PlaybackMode.cachedR2) {
        stateNotifier.value = state.copyWith(position: pos);
      }
    });

    _durationSub = _player.durationStream.listen((dur) {
      if (dur != null &&
          (state.mode == PlaybackMode.asset ||
              state.mode == PlaybackMode.cachedR2)) {
        stateNotifier.value = state.copyWith(duration: dur);
      }
    });

    _playerStateSub = _player.playerStateStream.listen((ps) {
      if (state.mode != PlaybackMode.asset &&
          state.mode != PlaybackMode.cachedR2) {
        return;
      }

      final completed = ps.processingState == ProcessingState.completed;
      stateNotifier.value = state.copyWith(
        isPlaying: ps.playing && !completed,
        isLoading: ps.processingState == ProcessingState.loading ||
            ps.processingState == ProcessingState.buffering,
      );

      if (completed) {
        final completedOrder = state.activeOrderIndex;
        if (completedOrder != null) {
          _completedController.add(completedOrder);
        }
      }
    });
  }

  /// 3-Tier Playback Resolution:
  /// Tier 1: Bundled Chapter 1 asset (`assets/audio/<file>`)
  /// Tier 2: Cloudflare R2 LRU cached stream
  /// Tier 3: Offline/Dev FlutterTts fallback
  Future<void> playShloka(ShlokaModel shloka, String lang) async {
    final gen = ++_playGeneration;
    await stop();

    if (gen != _playGeneration) return;

    stateNotifier.value = state.copyWith(
      isLoading: true,
      isPlaying: false,
      position: Duration.zero,
      duration: Duration.zero,
      activeOrderIndex: shloka.orderIndex,
      activeLang: lang,
    );

    final filename = shloka.audioFilenameForLang(lang);

    // Tier 1: Bundled Chapter 1 local asset
    if (shloka.isBundled) {
      try {
        await _player.setAudioSource(AudioSource.asset('assets/audio/$filename'));
        if (gen != _playGeneration) return;
        await _player.setSpeed(_playbackSpeed);
        stateNotifier.value = state.copyWith(
          mode: PlaybackMode.asset,
          isLoading: false,
          isPlaying: true,
        );
        unawaited(_player.play());
        return;
      } catch (e) {
        debugPrint(
          'Bundled asset assets/audio/$filename unavailable, falling back to TTS: $e',
        );
      }
    } else {
      // Tier 2: Cloudflare R2 LRU Cache
      final baseUrl = _catalogService.effectiveR2BaseUrl;
      if (baseUrl.isNotEmpty) {
        final url = '$baseUrl/$filename';
        try {
          File? cachedFile = (await _cacheManager.getFileFromCache(url))?.file;
          cachedFile ??= await _cacheManager.getSingleFile(url);
          if (gen != _playGeneration) return;

          await _player.setAudioSource(AudioSource.file(cachedFile.path));
          if (gen != _playGeneration) return;
          await _player.setSpeed(_playbackSpeed);
          stateNotifier.value = state.copyWith(
            mode: PlaybackMode.cachedR2,
            isLoading: false,
            isPlaying: true,
          );
          unawaited(_player.play());
          return;
        } catch (e) {
          debugPrint('R2 audio fetch failed ($url), falling back to TTS: $e');
        }
      }
    }

    if (gen != _playGeneration) return;

    // Tier 3: Offline / Dev TTS Fallback
    await _playTtsFallback(shloka, lang);
  }

  Future<void> _playTtsFallback(ShlokaModel shloka, String lang) async {
    final content = shloka.contentForLang(lang);
    final spokenText = '${content.meaning}. ${content.lifeLesson}';
    final locale = _localeForLang(lang);

    await _tts.setLanguage(locale);
    await _tts.setSpeechRate(_ttsRateFromPlaybackSpeed(_playbackSpeed));

    // Estimate rough duration for scrubber visual feedback in TTS mode.
    final wordCount = spokenText.split(RegExp(r'\s+')).length;
    final estimatedSeconds = (wordCount / (2.3 * _playbackSpeed)).round().clamp(5, 180);

    stateNotifier.value = state.copyWith(
      mode: PlaybackMode.ttsFallback,
      isLoading: false,
      isPlaying: true,
      position: Duration.zero,
      duration: Duration(seconds: estimatedSeconds),
    );

    await _tts.speak(spokenText);
  }

  /// Speaks a single English vocabulary word clearly at 0.85x rate (`en-IN`).
  Future<void> speakWord(String word) async {
    if (word.trim().isEmpty) return;
    await pause();
    await _tts.stop();
    await _tts.setLanguage('en-IN');
    await _tts.setSpeechRate(0.42); // ~0.85x natural rate in flutter_tts
    await _tts.speak(word.trim());
  }

  Future<void> togglePlayPause(ShlokaModel shloka, String lang) async {
    if (state.activeOrderIndex != shloka.orderIndex || state.activeLang != lang) {
      await playShloka(shloka, lang);
      return;
    }

    if (state.mode == PlaybackMode.ttsFallback) {
      if (state.isPlaying) {
        await _tts.stop();
        stateNotifier.value = state.copyWith(isPlaying: false);
      } else {
        await _playTtsFallback(shloka, lang);
      }
      return;
    }

    if (_player.playing) {
      await _player.pause();
      stateNotifier.value = state.copyWith(isPlaying: false);
    } else {
      if (_player.processingState == ProcessingState.completed) {
        await _player.seek(Duration.zero);
      }
      await _player.play();
      stateNotifier.value = state.copyWith(isPlaying: true);
    }
  }

  Future<void> pause() async {
    if (state.mode == PlaybackMode.ttsFallback) {
      await _tts.stop();
    } else if (_player.playing) {
      await _player.pause();
    }
    stateNotifier.value = state.copyWith(isPlaying: false);
  }

  Future<void> stop() async {
    await _tts.stop();
    try {
      await _player.stop();
    } catch (_) {}
    stateNotifier.value = state.copyWith(
      isPlaying: false,
      isLoading: false,
      position: Duration.zero,
    );
  }

  Future<void> seek(Duration position) async {
    if (state.mode == PlaybackMode.asset || state.mode == PlaybackMode.cachedR2) {
      await _player.seek(position);
    }
  }

  Future<void> setSpeed(double speed) async {
    _playbackSpeed = speed;
    stateNotifier.value = state.copyWith(speed: speed);
    if (state.mode == PlaybackMode.asset || state.mode == PlaybackMode.cachedR2) {
      await _player.setSpeed(speed);
    } else if (state.mode == PlaybackMode.ttsFallback) {
      await _tts.setSpeechRate(_ttsRateFromPlaybackSpeed(speed));
    }
  }

  /// Background preload for `orderIndex + 1` (non-bundled R2 audio).
  Future<void> preloadShloka(ShlokaModel shloka, String lang) async {
    if (shloka.isBundled) return;
    final baseUrl = _catalogService.effectiveR2BaseUrl;
    if (baseUrl.isEmpty) return;

    final url = '$baseUrl/${shloka.audioFilenameForLang(lang)}';
    try {
      final existing = await _cacheManager.getFileFromCache(url);
      if (existing == null) {
        await _cacheManager.downloadFile(url);
      }
    } catch (_) {
      // Silently ignore preload failures when offline.
    }
  }

  /// Pro feature: downloads all `.ogg` files for a chapter in the selected language.
  Future<int> downloadChapterAudio(
    List<ShlokaModel> chapterShlokas,
    String lang, {
    void Function(int completed, int total)? onProgress,
  }) async {
    final baseUrl = _catalogService.effectiveR2BaseUrl;
    int cachedCount = 0;
    final total = chapterShlokas.length;

    for (var i = 0; i < total; i++) {
      final shloka = chapterShlokas[i];
      if (shloka.isBundled) {
        cachedCount++;
      } else if (baseUrl.isNotEmpty) {
        final url = '$baseUrl/${shloka.audioFilenameForLang(lang)}';
        try {
          await _cacheManager.getSingleFile(url);
          cachedCount++;
        } catch (_) {}
      }
      onProgress?.call(i + 1, total);
    }
    return cachedCount;
  }

  Future<double> getAudioCacheSizeMb() async {
    try {
      final tempDir = await getTemporaryDirectory();
      final cacheDir = Directory('${tempDir.path}/${ShlokaAudioCacheManager.cacheKey}');
      if (!await cacheDir.exists()) return 0.0;

      int totalBytes = 0;
      await for (final entity in cacheDir.list(recursive: true, followLinks: false)) {
        if (entity is File) {
          totalBytes += await entity.length();
        }
      }
      return totalBytes / (1024 * 1024);
    } catch (_) {
      return 0.0;
    }
  }

  Future<void> clearAudioCache() async {
    await _cacheManager.emptyCache();
  }

  String _localeForLang(String lang) {
    switch (lang) {
      case 'mr':
        return 'mr-IN';
      case 'hi':
        return 'hi-IN';
      case 'en':
      default:
        return 'en-IN';
    }
  }

  double _ttsRateFromPlaybackSpeed(double speed) {
    if (speed <= 0.8) return 0.38;
    if (speed >= 1.2) return 0.62;
    return 0.50;
  }

  Future<void> dispose() async {
    await _positionSub?.cancel();
    await _durationSub?.cancel();
    await _playerStateSub?.cancel();
    await _completedController.close();
    await _tts.stop();
    await _player.dispose();
    stateNotifier.dispose();
  }
}
