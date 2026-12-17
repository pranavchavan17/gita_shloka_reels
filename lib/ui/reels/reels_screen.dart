import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme/reel_themes.dart';
import '../../core/utils/date_utils.dart';
import '../../data/models/shloka_model.dart';
import '../../services/catalog_service.dart';
import '../../services/hybrid_audio_service.dart';
import '../../services/progress_service.dart';
import '../../services/subscription_service.dart';
import '../paywall/pro_paywall_sheet.dart';
import 'widgets/share_card_template.dart';
import 'widgets/shloka_reel_card.dart';

class ReelsScreen extends StatefulWidget {
  final CatalogService catalogService;
  final HybridAudioService audioService;
  final SubscriptionService subscriptionService;
  final ProgressService progressService;
  final ValueNotifier<int?> jumpToOrderIndexNotifier;
  final bool isVisible;

  const ReelsScreen({
    super.key,
    required this.catalogService,
    required this.audioService,
    required this.subscriptionService,
    required this.progressService,
    required this.jumpToOrderIndexNotifier,
    required this.isVisible,
  });

  @override
  State<ReelsScreen> createState() => _ReelsScreenState();
}

class _ReelsScreenState extends State<ReelsScreen> {
  static const List<String> _langs = ['en', 'mr', 'hi'];
  static const List<double> _speeds = [0.75, 1.0, 1.25];

  late final PageController _pageController;
  final ScreenshotController _screenshotController = ScreenshotController();
  StreamSubscription<int>? _completionSub;

  late int _currentPage;
  late String _activeLang;
  late double _activeSpeed;
  late bool _autoAdvance;
  bool _isSharing = false;

  @override
  void initState() {
    super.initState();
    final total = widget.catalogService.shlokas.length;
    final savedPage = widget.progressService.lastWatchedIndex;
    _currentPage = total > 0 ? savedPage.clamp(0, total - 1) : 0;
    _activeLang = widget.progressService.preferredLang;
    _activeSpeed = widget.progressService.preferredSpeed;
    _autoAdvance = widget.progressService.autoAdvance;

    _pageController = PageController(initialPage: _currentPage);

    widget.jumpToOrderIndexNotifier.addListener(_handleJumpRequest);
    widget.progressService.addListener(_syncPrefsFromProgress);

    _completionSub = widget.audioService.onShlokaCompleted.listen((completedOrder) {
      if (!mounted) return;
      final list = widget.catalogService.shlokas;
      if (_currentPage >= list.length) return;
      final current = list[_currentPage];
      if (current.orderIndex == completedOrder) {
        widget.progressService.markShlokaCompleted(current, lang: _activeLang);
        if (_autoAdvance && widget.isVisible && _currentPage + 1 < list.length) {
          _pageController.nextPage(
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutCubic,
          );
        }
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.isVisible && widget.catalogService.shlokas.isNotEmpty) {
        _activatePage(_currentPage);
      }
    });
  }

  @override
  void didUpdateWidget(covariant ReelsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isVisible && !widget.isVisible) {
      widget.audioService.pause();
    }
  }

  void _syncPrefsFromProgress() {
    if (!mounted) return;
    final prefLang = widget.progressService.preferredLang;
    final prefSpeed = widget.progressService.preferredSpeed;
    final prefAuto = widget.progressService.autoAdvance;

    if (prefLang != _activeLang ||
        prefSpeed != _activeSpeed ||
        prefAuto != _autoAdvance) {
      setState(() {
        _activeLang = prefLang;
        _activeSpeed = prefSpeed;
        _autoAdvance = prefAuto;
      });
    }
  }

  void _handleJumpRequest() {
    final targetOrder = widget.jumpToOrderIndexNotifier.value;
    if (targetOrder == null) return;
    widget.jumpToOrderIndexNotifier.value = null;

    final targetIndex = widget.catalogService.indexOfOrderIndex(targetOrder);
    if (targetIndex < 0) return;

    if (_pageController.hasClients) {
      _pageController.jumpToPage(targetIndex);
    }
    _currentPage = targetIndex;
    _activatePage(targetIndex);
  }

  Future<void> _activatePage(int pageIndex) async {
    final list = widget.catalogService.shlokas;
    if (pageIndex < 0 || pageIndex >= list.length) return;

    final shloka = list[pageIndex];
    await widget.progressService.setLastWatchedIndex(pageIndex);

    final allowed = widget.subscriptionService.canAccessShloka(shloka);
    if (!allowed) {
      await widget.audioService.stop();
      if (mounted) {
        await ProPaywallSheet.show(context, widget.subscriptionService);
      }
      return;
    }

    await widget.subscriptionService.recordFreePreviewView(shloka);
    await widget.audioService.setSpeed(_activeSpeed);
    await widget.audioService.playShloka(shloka, _activeLang);

    // Preload next shloka (orderIndex + 1) in background.
    if (pageIndex + 1 < list.length) {
      unawaited(widget.audioService.preloadShloka(list[pageIndex + 1], _activeLang));
    }
  }

  Future<void> _cycleLanguage(ShlokaModel shloka) async {
    final nextIdx = (_langs.indexOf(_activeLang) + 1) % _langs.length;
    final nextLang = _langs[nextIdx];
    setState(() => _activeLang = nextLang);
    await widget.progressService.setPreferredLang(nextLang);
    if (widget.subscriptionService.canAccessShloka(shloka)) {
      await widget.audioService.playShloka(shloka, nextLang);
    }
  }

  Future<void> _cycleSpeed() async {
    final nextIdx = (_speeds.indexOf(_activeSpeed) + 1) % _speeds.length;
    final nextSpeed = _speeds[nextIdx];
    setState(() => _activeSpeed = nextSpeed);
    await widget.progressService.setPreferredSpeed(nextSpeed);
    await widget.audioService.setSpeed(nextSpeed);
  }

  Future<void> _shareAsWhatsAppStatus(ShlokaModel shloka) async {
    if (_isSharing) return;
    setState(() => _isSharing = true);
    try {
      final bytes = await _screenshotController.captureFromWidget(
        ShareCardTemplate(shloka: shloka, lang: _activeLang),
        context: context,
        pixelRatio: 3.0,
        targetSize: const Size(360, 640),
      );
      final tempDir = await getTemporaryDirectory();
      final file = File(
        '${tempDir.path}/gita_shloka_${shloka.chapter}_${shloka.verse}_$_activeLang.png',
      );
      await file.writeAsBytes(bytes);

      await Share.shareXFiles(
        [XFile(file.path)],
        text:
            'Bhagavad Gita ${shloka.verseTag}\n${shloka.sanskrit}\n\nShared via Gita Shloka Reels',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not generate share card: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  void _openChapterJumpSheet() {
    final shlokas = widget.catalogService.shlokas;
    final chapters = <int, List<ShlokaModel>>{};
    for (final s in shlokas) {
      chapters.putIfAbsent(s.chapter, () => []).add(s);
    }

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF0F172A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final bottomPad = MediaQuery.paddingOf(ctx).bottom;
        return Padding(
          padding: EdgeInsets.fromLTRB(18, 14, 18, 18 + bottomPad),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Jump to Shloka',
                style: ReelThemes.uiTextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: chapters.entries.map((entry) {
                    final list = entry.value;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          list.first.chapterTitleForLang(_activeLang),
                          style: ReelThemes.bodyStyle(
                            _activeLang,
                            fontSize: 14,
                            color: ReelThemes.goldAccent,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: list.map((s) {
                            final idx = widget.catalogService
                                .indexOfOrderIndex(s.orderIndex);
                            final isCurrent = idx == _currentPage;
                            return InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () {
                                Navigator.of(ctx).pop();
                                _pageController.jumpToPage(idx);
                                setState(() => _currentPage = idx);
                                _activatePage(idx);
                              },
                              child: Container(
                                width: 46,
                                height: 38,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: isCurrent
                                      ? ReelThemes.goldAccent
                                      : Colors.white.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  s.verseTag,
                                  style: ReelThemes.uiTextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: isCurrent
                                        ? const Color(0xFF0B1120)
                                        : Colors.white,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 16),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _langPillLabel(String lang) {
    switch (lang) {
      case 'mr':
        return 'मराठी';
      case 'hi':
        return 'हिंदी';
      default:
        return 'EN';
    }
  }

  @override
  void dispose() {
    widget.jumpToOrderIndexNotifier.removeListener(_handleJumpRequest);
    widget.progressService.removeListener(_syncPrefsFromProgress);
    _completionSub?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<ShlokaModel>>(
      valueListenable: widget.catalogService.shlokasNotifier,
      builder: (context, shlokas, _) {
        if (shlokas.isEmpty) {
          return const Center(
            child: CircularProgressIndicator(color: ReelThemes.goldAccent),
          );
        }

        return ValueListenableBuilder<bool>(
          valueListenable: widget.subscriptionService.isPro,
          builder: (context, isPro, __) {
            return PageView.builder(
              controller: _pageController,
              scrollDirection: Axis.vertical,
              itemCount: shlokas.length,
              onPageChanged: (index) {
                setState(() => _currentPage = index);
                _activatePage(index);
              },
              itemBuilder: (context, index) {
                final shloka = shlokas[index];
                final palette = ReelThemes.fromKey(shloka.theme);
                final isLocked = !widget.subscriptionService.canAccessShloka(shloka);

                return Container(
                  decoration: BoxDecoration(
                    gradient: palette.backgroundGradient,
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: Stack(
                      children: [
                        // Main Column: Header + Scrollable Content + Bottom Scrubber
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                          child: Column(
                            children: [
                              // Top Header
                              Row(
                                children: [
                                  InkWell(
                                    borderRadius: BorderRadius.circular(24),
                                    onTap: _openChapterJumpSheet,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 7,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(alpha: 0.35),
                                        borderRadius: BorderRadius.circular(24),
                                        border: Border.all(
                                          color: ReelThemes.goldAccent
                                              .withValues(alpha: 0.45),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            'Chapter ${shloka.chapter} • ${shloka.verseTag}',
                                            style: ReelThemes.uiTextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: ReelThemes.softGold,
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          const Icon(
                                            Icons.keyboard_arrow_down_rounded,
                                            color: ReelThemes.softGold,
                                            size: 18,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  // Streak Badge
                                  AnimatedBuilder(
                                    animation: widget.progressService,
                                    builder: (_, __) => Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(alpha: 0.35),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        '🔥 ${widget.progressService.currentStreak}d',
                                        style: ReelThemes.uiTextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  // Pro Crown Badge
                                  InkWell(
                                    borderRadius: BorderRadius.circular(20),
                                    onTap: () {
                                      if (!isPro) {
                                        ProPaywallSheet.show(
                                          context,
                                          widget.subscriptionService,
                                        );
                                      } else {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text('Gita Reels Pro is active'),
                                            duration: Duration(seconds: 2),
                                          ),
                                        );
                                      }
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isPro
                                            ? ReelThemes.goldAccent
                                            : Colors.black.withValues(alpha: 0.35),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: ReelThemes.goldAccent
                                              .withValues(alpha: 0.7),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.workspace_premium_rounded,
                                            size: 15,
                                            color: isPro
                                                ? const Color(0xFF0B1120)
                                                : ReelThemes.goldAccent,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            isPro ? 'PRO' : '₹99',
                                            style: ReelThemes.uiTextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              color: isPro
                                                  ? const Color(0xFF0B1120)
                                                  : ReelThemes.goldAccent,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // Center Scrollable Shloka Card
                              Expanded(
                                child: ShlokaReelCard(
                                  key: ValueKey('card_${shloka.orderIndex}'),
                                  shloka: shloka,
                                  lang: _activeLang,
                                  isLocked: isLocked,
                                  onUnlockTap: () => ProPaywallSheet.show(
                                    context,
                                    widget.subscriptionService,
                                  ),
                                  onSpeakVocab: () => widget.audioService
                                      .speakWord(shloka.en.vocab.word),
                                ),
                              ),

                              // Bottom Audio Scrubber + Auto Next
                              ValueListenableBuilder<AudioPlaybackSnapshot>(
                                valueListenable: widget.audioService.stateNotifier,
                                builder: (_, audioState, __) {
                                  final isCurrent =
                                      audioState.activeOrderIndex ==
                                          shloka.orderIndex;
                                  final durationMs = isCurrent
                                      ? audioState.duration.inMilliseconds
                                      : 0;
                                  final posMs = isCurrent
                                      ? audioState.position.inMilliseconds
                                          .clamp(0, durationMs > 0 ? durationMs : 1)
                                      : 0;

                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.34),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Row(
                                      children: [
                                        Text(
                                          AppDateUtils.formatDuration(
                                            isCurrent
                                                ? audioState.position
                                                : Duration.zero,
                                          ),
                                          style: ReelThemes.uiTextStyle(
                                            fontSize: 11,
                                            color: Colors.white70,
                                          ),
                                        ),
                                        Expanded(
                                          child: SliderTheme(
                                            data: SliderTheme.of(context).copyWith(
                                              trackHeight: 2.5,
                                              thumbShape:
                                                  const RoundSliderThumbShape(
                                                enabledThumbRadius: 6,
                                              ),
                                              overlayShape:
                                                  const RoundSliderOverlayShape(
                                                overlayRadius: 12,
                                              ),
                                              activeTrackColor:
                                                  ReelThemes.goldAccent,
                                              inactiveTrackColor: Colors.white24,
                                              thumbColor: ReelThemes.goldAccent,
                                            ),
                                            child: Slider(
                                              value: durationMs > 0
                                                  ? posMs / durationMs
                                                  : 0.0,
                                              onChanged: durationMs > 0 &&
                                                      audioState.mode !=
                                                          PlaybackMode.ttsFallback
                                                  ? (v) {
                                                      widget.audioService.seek(
                                                        Duration(
                                                          milliseconds:
                                                              (v * durationMs)
                                                                  .round(),
                                                        ),
                                                      );
                                                    }
                                                  : null,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          AppDateUtils.formatDuration(
                                            isCurrent
                                                ? audioState.duration
                                                : Duration.zero,
                                          ),
                                          style: ReelThemes.uiTextStyle(
                                            fontSize: 11,
                                            color: Colors.white70,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        InkWell(
                                          borderRadius: BorderRadius.circular(14),
                                          onTap: () {
                                            final next = !_autoAdvance;
                                            setState(() => _autoAdvance = next);
                                            widget.progressService
                                                .setAutoAdvance(next);
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: _autoAdvance
                                                  ? ReelThemes.goldAccent
                                                      .withValues(alpha: 0.22)
                                                  : Colors.white10,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              border: Border.all(
                                                color: _autoAdvance
                                                    ? ReelThemes.goldAccent
                                                    : Colors.white24,
                                              ),
                                            ),
                                            child: Text(
                                              'Auto Next',
                                              style: ReelThemes.uiTextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                color: _autoAdvance
                                                    ? ReelThemes.goldAccent
                                                    : Colors.white54,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),

                        // Right-Side Floating Action Rail
                        Positioned(
                          right: 12,
                          bottom: 84,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // 1. Language Switcher Pill
                              _RailPillButton(
                                label: _langPillLabel(_activeLang),
                                icon: Icons.language_rounded,
                                onTap: () => _cycleLanguage(shloka),
                              ),
                              const SizedBox(height: 14),

                              // 2. Play/Pause + Audio Progress Ring
                              ValueListenableBuilder<AudioPlaybackSnapshot>(
                                valueListenable: widget.audioService.stateNotifier,
                                builder: (_, audioState, __) {
                                  final isCurrent =
                                      audioState.activeOrderIndex ==
                                          shloka.orderIndex;
                                  final isPlaying =
                                      isCurrent && audioState.isPlaying;
                                  final isLoading =
                                      isCurrent && audioState.isLoading;
                                  final progress =
                                      isCurrent ? audioState.progress : 0.0;

                                  return GestureDetector(
                                    onTap: isLocked
                                        ? () => ProPaywallSheet.show(
                                              context,
                                              widget.subscriptionService,
                                            )
                                        : () => widget.audioService
                                            .togglePlayPause(shloka, _activeLang),
                                    child: SizedBox(
                                      width: 52,
                                      height: 52,
                                      child: Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          SizedBox(
                                            width: 52,
                                            height: 52,
                                            child: CircularProgressIndicator(
                                              value: isLoading ? null : progress,
                                              strokeWidth: 3,
                                              backgroundColor: Colors.white24,
                                              color: ReelThemes.goldAccent,
                                            ),
                                          ),
                                          Container(
                                            width: 44,
                                            height: 44,
                                            decoration: BoxDecoration(
                                              color: Colors.black
                                                  .withValues(alpha: 0.55),
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(
                                              isPlaying
                                                  ? Icons.pause_rounded
                                                  : Icons.play_arrow_rounded,
                                              color: Colors.white,
                                              size: 26,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 8),

                              // Speed Chip
                              InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: _cycleSpeed,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.5),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: Colors.white24,
                                    ),
                                  ),
                                  child: Text(
                                    '${_activeSpeed == 1.0 ? '1' : _activeSpeed}x',
                                    style: ReelThemes.uiTextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: ReelThemes.softGold,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),

                              // 3. Bookmark Icon
                              AnimatedBuilder(
                                animation: widget.progressService,
                                builder: (_, __) {
                                  final saved = widget.progressService
                                      .isBookmarked(shloka.orderIndex);
                                  return _RailIconButton(
                                    icon: saved
                                        ? Icons.bookmark_rounded
                                        : Icons.bookmark_border_rounded,
                                    color: saved
                                        ? ReelThemes.goldAccent
                                        : Colors.white,
                                    label: saved ? 'Saved' : 'Save',
                                    onTap: () => widget.progressService
                                        .toggleBookmark(shloka.orderIndex),
                                  );
                                },
                              ),
                              const SizedBox(height: 14),

                              // 4. WhatsApp Status Share Icon
                              _RailIconButton(
                                icon: _isSharing
                                    ? Icons.hourglass_top_rounded
                                    : Icons.share_rounded,
                                color: Colors.white,
                                label: 'Status',
                                onTap: () => _shareAsWhatsAppStatus(shloka),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

class _RailPillButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _RailPillButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: Container(
        width: 52,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: ReelThemes.goldAccent.withValues(alpha: 0.6),
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: ReelThemes.goldAccent, size: 18),
            const SizedBox(height: 2),
            Text(
              label,
              style: ReelThemes.bodyStyle(
                'mr',
                fontSize: 10,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RailIconButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  const _RailIconButton({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.48),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white24),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: ReelThemes.uiTextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: Colors.white70,
            ),
          ),
        ],
      ),
    );
  }
}
