import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../core/utils/date_utils.dart';
import '../data/models/shloka_model.dart';

class LearnedVocabItem {
  final int orderIndex;
  final String verseTag;
  final String word;
  final String pronunciation;
  final String meaningMr;
  final String meaningHi;
  final bool mastered;

  const LearnedVocabItem({
    required this.orderIndex,
    required this.verseTag,
    required this.word,
    required this.pronunciation,
    required this.meaningMr,
    required this.meaningHi,
    this.mastered = false,
  });

  factory LearnedVocabItem.fromMap(Map<dynamic, dynamic> map) {
    return LearnedVocabItem(
      orderIndex: (map['order_index'] as num?)?.toInt() ?? 0,
      verseTag: map['verse_tag']?.toString() ?? '',
      word: map['word']?.toString() ?? '',
      pronunciation: map['pronunciation']?.toString() ?? '',
      meaningMr: map['meaning_mr']?.toString() ?? '',
      meaningHi: map['meaning_hi']?.toString() ?? '',
      mastered: map['mastered'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
        'order_index': orderIndex,
        'verse_tag': verseTag,
        'word': word,
        'pronunciation': pronunciation,
        'meaning_mr': meaningMr,
        'meaning_hi': meaningHi,
        'mastered': mastered,
      };

  LearnedVocabItem copyWith({bool? mastered}) {
    return LearnedVocabItem(
      orderIndex: orderIndex,
      verseTag: verseTag,
      word: word,
      pronunciation: pronunciation,
      meaningMr: meaningMr,
      meaningHi: meaningHi,
      mastered: mastered ?? this.mastered,
    );
  }
}

class ProgressService extends ChangeNotifier {
  static const String _boxName = 'progress_box';

  static const String _lastWatchedKey = 'last_watched_index';
  static const String _completedKey = 'completed_indices';
  static const String _bookmarkedKey = 'bookmarked_indices';
  static const String _learnedVocabKey = 'learned_vocab_words';
  static const String _streakKey = 'current_streak';
  static const String _lastActiveDateKey = 'last_active_date';

  // User preferences stored alongside progress
  static const String _preferredLangKey = 'preferred_lang';
  static const String _preferredSpeedKey = 'preferred_speed';
  static const String _autoAdvanceKey = 'auto_advance';

  late final Box<dynamic> _box;

  Future<void> init() async {
    _box = await Hive.openBox<dynamic>(_boxName);
    await _touchDailyStreak();
  }

  int get lastWatchedIndex =>
      (_box.get(_lastWatchedKey, defaultValue: 0) as num).toInt();

  List<int> get completedIndices {
    final raw =
        _box.get(_completedKey, defaultValue: <dynamic>[]) as List<dynamic>;
    return raw.map((e) => (e as num).toInt()).toList();
  }

  List<int> get bookmarkedIndices {
    final raw =
        _box.get(_bookmarkedKey, defaultValue: <dynamic>[]) as List<dynamic>;
    return raw.map((e) => (e as num).toInt()).toList();
  }

  List<LearnedVocabItem> get learnedVocabWords {
    final raw =
        _box.get(_learnedVocabKey, defaultValue: <dynamic>[]) as List<dynamic>;
    return raw
        .map((e) => LearnedVocabItem.fromMap(Map<dynamic, dynamic>.from(e as Map)))
        .toList();
  }

  int get currentStreak =>
      (_box.get(_streakKey, defaultValue: 1) as num).toInt();

  String get preferredLang =>
      _box.get(_preferredLangKey, defaultValue: 'en') as String;

  double get preferredSpeed =>
      (_box.get(_preferredSpeedKey, defaultValue: 1.0) as num).toDouble();

  bool get autoAdvance =>
      _box.get(_autoAdvanceKey, defaultValue: true) as bool;

  bool isBookmarked(int orderIndex) => bookmarkedIndices.contains(orderIndex);

  bool isCompleted(int orderIndex) => completedIndices.contains(orderIndex);

  Future<void> setLastWatchedIndex(int pageIndex) async {
    await _box.put(_lastWatchedKey, pageIndex);
  }

  Future<void> setPreferredLang(String lang) async {
    await _box.put(_preferredLangKey, lang);
    notifyListeners();
  }

  Future<void> setPreferredSpeed(double speed) async {
    await _box.put(_preferredSpeedKey, speed);
    notifyListeners();
  }

  Future<void> setAutoAdvance(bool enabled) async {
    await _box.put(_autoAdvanceKey, enabled);
    notifyListeners();
  }

  Future<void> toggleBookmark(int orderIndex) async {
    final current = bookmarkedIndices;
    if (current.contains(orderIndex)) {
      current.remove(orderIndex);
    } else {
      current.add(orderIndex);
    }
    await _box.put(_bookmarkedKey, current);
    notifyListeners();
  }

  Future<void> markShlokaCompleted(ShlokaModel shloka, {required String lang}) async {
    final current = completedIndices;
    if (!current.contains(shloka.orderIndex)) {
      current.add(shloka.orderIndex);
      await _box.put(_completedKey, current);
    }

    // Auto-save English vocabulary word from completed English reels.
    if (lang == 'en' && shloka.en.vocab.word.trim().isNotEmpty) {
      await addLearnedVocab(shloka);
    }

    await _touchDailyStreak();
    notifyListeners();
  }

  Future<void> addLearnedVocab(ShlokaModel shloka) async {
    final vocab = shloka.en.vocab;
    if (vocab.word.trim().isEmpty) return;

    final list = learnedVocabWords;
    final exists = list.any((item) => item.orderIndex == shloka.orderIndex);
    if (!exists) {
      list.insert(
        0,
        LearnedVocabItem(
          orderIndex: shloka.orderIndex,
          verseTag: shloka.verseTag,
          word: vocab.word,
          pronunciation: vocab.pronunciation,
          meaningMr: vocab.meaningMr,
          meaningHi: vocab.meaningHi,
        ),
      );
      await _box.put(_learnedVocabKey, list.map((e) => e.toMap()).toList());
      notifyListeners();
    }
  }

  Future<void> toggleVocabMastered(int orderIndex) async {
    final list = learnedVocabWords;
    final updated = list.map((item) {
      if (item.orderIndex == orderIndex) {
        return item.copyWith(mastered: !item.mastered);
      }
      return item;
    }).toList();
    await _box.put(_learnedVocabKey, updated.map((e) => e.toMap()).toList());
    notifyListeners();
  }

  Future<void> _touchDailyStreak() async {
    final today = AppDateUtils.todayKey();
    final yesterday = AppDateUtils.yesterdayKey();
    final lastDate = _box.get(_lastActiveDateKey) as String?;

    if (lastDate == today) return;

    int streak = (_box.get(_streakKey, defaultValue: 0) as num).toInt();
    if (lastDate == yesterday) {
      streak += 1;
    } else {
      streak = 1;
    }

    await _box.put(_streakKey, streak);
    await _box.put(_lastActiveDateKey, today);
  }
}
