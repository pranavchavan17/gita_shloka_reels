class ShlokaCatalog {
  final String version;
  final String r2BaseUrl;
  final List<ShlokaModel> shlokas;

  const ShlokaCatalog({
    required this.version,
    required this.r2BaseUrl,
    required this.shlokas,
  });

  factory ShlokaCatalog.fromJson(Map<String, dynamic> json) {
    final rawList = (json['shlokas'] as List<dynamic>? ?? [])
        .map((e) => ShlokaModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList()
      ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));

    return ShlokaCatalog(
      version: json['version']?.toString() ?? '1.0.0',
      r2BaseUrl: json['r2_base_url']?.toString() ?? '',
      shlokas: rawList,
    );
  }

  Map<String, dynamic> toJson() => {
        'version': version,
        'r2_base_url': r2BaseUrl,
        'shlokas': shlokas.map((s) => s.toJson()).toList(),
      };
}

class VocabModel {
  final String word;
  final String pronunciation;
  final String meaningMr;
  final String meaningHi;

  const VocabModel({
    required this.word,
    required this.pronunciation,
    required this.meaningMr,
    required this.meaningHi,
  });

  factory VocabModel.fromJson(Map<String, dynamic> json) {
    return VocabModel(
      word: json['word']?.toString() ?? '',
      pronunciation: json['pronunciation']?.toString() ?? '',
      meaningMr: json['meaning_mr']?.toString() ?? '',
      meaningHi: json['meaning_hi']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'word': word,
        'pronunciation': pronunciation,
        'meaning_mr': meaningMr,
        'meaning_hi': meaningHi,
      };
}

class LocalizedTextContent {
  final String meaning;
  final String lifeLesson;

  const LocalizedTextContent({
    required this.meaning,
    required this.lifeLesson,
  });

  factory LocalizedTextContent.fromJson(Map<String, dynamic> json) {
    return LocalizedTextContent(
      meaning: json['meaning']?.toString() ?? '',
      lifeLesson: json['life_lesson']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'meaning': meaning,
        'life_lesson': lifeLesson,
      };
}

class EnglishContent extends LocalizedTextContent {
  final VocabModel vocab;

  const EnglishContent({
    required super.meaning,
    required super.lifeLesson,
    required this.vocab,
  });

  factory EnglishContent.fromJson(Map<String, dynamic> json) {
    return EnglishContent(
      meaning: json['meaning']?.toString() ?? '',
      lifeLesson: json['life_lesson']?.toString() ?? '',
      vocab: VocabModel.fromJson(
        Map<String, dynamic>.from(json['vocab'] as Map? ?? const {}),
      ),
    );
  }

  @override
  Map<String, dynamic> toJson() => {
        'meaning': meaning,
        'life_lesson': lifeLesson,
        'vocab': vocab.toJson(),
      };
}

class ShlokaModel {
  final int orderIndex;
  final int chapter;
  final int verse;
  final bool isBundled;
  final String theme;
  final Map<String, String> chapterTitle;
  final String sanskrit;
  final EnglishContent en;
  final LocalizedTextContent mr;
  final LocalizedTextContent hi;
  final Map<String, String> audio;

  const ShlokaModel({
    required this.orderIndex,
    required this.chapter,
    required this.verse,
    required this.isBundled,
    required this.theme,
    required this.chapterTitle,
    required this.sanskrit,
    required this.en,
    required this.mr,
    required this.hi,
    required this.audio,
  });

  factory ShlokaModel.fromJson(Map<String, dynamic> json) {
    final rawTitles = Map<String, dynamic>.from(
      json['chapter_title'] as Map? ?? const {},
    );
    final rawAudio = Map<String, dynamic>.from(
      json['audio'] as Map? ?? const {},
    );

    return ShlokaModel(
      orderIndex: (json['order_index'] as num).toInt(),
      chapter: (json['chapter'] as num).toInt(),
      verse: (json['verse'] as num).toInt(),
      isBundled: json['is_bundled'] as bool? ?? false,
      theme: json['theme']?.toString() ?? 'kurukshetra_dawn',
      chapterTitle: rawTitles.map((k, v) => MapEntry(k, v.toString())),
      sanskrit: json['sanskrit']?.toString() ?? '',
      en: EnglishContent.fromJson(
        Map<String, dynamic>.from(json['en'] as Map? ?? const {}),
      ),
      mr: LocalizedTextContent.fromJson(
        Map<String, dynamic>.from(json['mr'] as Map? ?? const {}),
      ),
      hi: LocalizedTextContent.fromJson(
        Map<String, dynamic>.from(json['hi'] as Map? ?? const {}),
      ),
      audio: rawAudio.map((k, v) => MapEntry(k, v.toString())),
    );
  }

  Map<String, dynamic> toJson() => {
        'order_index': orderIndex,
        'chapter': chapter,
        'verse': verse,
        'is_bundled': isBundled,
        'theme': theme,
        'chapter_title': chapterTitle,
        'sanskrit': sanskrit,
        'en': en.toJson(),
        'mr': mr.toJson(),
        'hi': hi.toJson(),
        'audio': audio,
      };

  LocalizedTextContent contentForLang(String lang) {
    switch (lang) {
      case 'mr':
        return mr;
      case 'hi':
        return hi;
      case 'en':
      default:
        return en;
    }
  }

  String chapterTitleForLang(String lang) {
    return chapterTitle[lang] ?? chapterTitle['en'] ?? 'Chapter $chapter';
  }

  String audioFilenameForLang(String lang) {
    return audio[lang] ?? audio['en'] ?? '${chapter}_${verse}_$lang.ogg';
  }

  String get verseTag => '$chapter.$verse';
}
