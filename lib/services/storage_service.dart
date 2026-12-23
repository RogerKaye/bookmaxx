import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/language.dart';

class HighScoreEntry {
  final int score;
  final int level;
  final int wordsMade;
  final String dateIso; // e.g. '2026-12-23'

  const HighScoreEntry({
    required this.score,
    required this.level,
    required this.wordsMade,
    required this.dateIso,
  });

  Map<String, dynamic> toJson() => {
        's': score,
        'l': level,
        'w': wordsMade,
        'd': dateIso,
      };

  factory HighScoreEntry.fromJson(Map<String, dynamic> json) => HighScoreEntry(
        score: json['s'] as int? ?? 0,
        level: json['l'] as int? ?? 1,
        wordsMade: json['w'] as int? ?? 0,
        dateIso: json['d'] as String? ?? '',
      );
}

class WordRecordEntry {
  final String word;
  final int points;

  const WordRecordEntry({
    required this.word,
    required this.points,
  });

  int get length => word.length;

  Map<String, dynamic> toJson() => {
        'w': word,
        'p': points,
      };

  factory WordRecordEntry.fromJson(Map<String, dynamic> json) =>
      WordRecordEntry(
        word: json['w'] as String? ?? '',
        points: json['p'] as int? ?? 0,
      );
}

class PlayerStats {
  static const int maxTableEntries = 10;

  final int highScore;
  final int highestLevel;
  final String bestWord;
  final int bestWordScore;
  final String longestWord;
  final int totalWordsSubmitted;
  final int gamesPlayed;
  final List<HighScoreEntry> topScores;
  final List<WordRecordEntry> topLongestWords;
  final List<WordRecordEntry> topScoringWords;

  const PlayerStats({
    this.highScore = 0,
    this.highestLevel = 1,
    this.bestWord = '',
    this.bestWordScore = 0,
    this.longestWord = '',
    this.totalWordsSubmitted = 0,
    this.gamesPlayed = 0,
    this.topScores = const [],
    this.topLongestWords = const [],
    this.topScoringWords = const [],
  });

  PlayerStats copyWith({
    int? highScore,
    int? highestLevel,
    String? bestWord,
    int? bestWordScore,
    String? longestWord,
    int? totalWordsSubmitted,
    int? gamesPlayed,
    List<HighScoreEntry>? topScores,
    List<WordRecordEntry>? topLongestWords,
    List<WordRecordEntry>? topScoringWords,
  }) {
    return PlayerStats(
      highScore: highScore ?? this.highScore,
      highestLevel: highestLevel ?? this.highestLevel,
      bestWord: bestWord ?? this.bestWord,
      bestWordScore: bestWordScore ?? this.bestWordScore,
      longestWord: longestWord ?? this.longestWord,
      totalWordsSubmitted: totalWordsSubmitted ?? this.totalWordsSubmitted,
      gamesPlayed: gamesPlayed ?? this.gamesPlayed,
      topScores: topScores ?? this.topScores,
      topLongestWords: topLongestWords ?? this.topLongestWords,
      topScoringWords: topScoringWords ?? this.topScoringWords,
    );
  }

  /// Inserts a submitted word into both [topLongestWords] and [topScoringWords]
  /// (deduplicated by word, keeping the best score for that word, capped at 10).
  PlayerStats recordWord(String word, int points) {
    final longestMap = <String, WordRecordEntry>{
      for (final e in topLongestWords) e.word: e,
    };
    final prevLongest = longestMap[word];
    if (prevLongest == null || points > prevLongest.points) {
      longestMap[word] = WordRecordEntry(word: word, points: points);
    }
    final nextLongest = longestMap.values.toList()
      ..sort((a, b) {
        final lenCmp = b.length.compareTo(a.length);
        if (lenCmp != 0) return lenCmp;
        return b.points.compareTo(a.points);
      });

    final scoringMap = <String, WordRecordEntry>{
      for (final e in topScoringWords) e.word: e,
    };
    final prevScoring = scoringMap[word];
    if (prevScoring == null || points > prevScoring.points) {
      scoringMap[word] = WordRecordEntry(word: word, points: points);
    }
    final nextScoring = scoringMap.values.toList()
      ..sort((a, b) {
        final ptsCmp = b.points.compareTo(a.points);
        if (ptsCmp != 0) return ptsCmp;
        return b.length.compareTo(a.length);
      });

    return copyWith(
      topLongestWords: nextLongest.take(maxTableEntries).toList(),
      topScoringWords: nextScoring.take(maxTableEntries).toList(),
    );
  }

  /// Records a completed game into [topScores] (sorted highest score first, capped at 10).
  PlayerStats recordGameScore({
    required int score,
    required int level,
    required int wordsMade,
    DateTime? timestamp,
  }) {
    if (score <= 0) return this;
    final dt = timestamp ?? DateTime.now();
    final dateIso =
        '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

    final updated = [
      ...topScores,
      HighScoreEntry(
        score: score,
        level: level,
        wordsMade: wordsMade,
        dateIso: dateIso,
      ),
    ]..sort((a, b) => b.score.compareTo(a.score));

    return copyWith(
      highScore: score > highScore ? score : highScore,
      highestLevel: level > highestLevel ? level : highestLevel,
      topScores: updated.take(maxTableEntries).toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'highScore': highScore,
        'highestLevel': highestLevel,
        'bestWord': bestWord,
        'bestWordScore': bestWordScore,
        'longestWord': longestWord,
        'totalWordsSubmitted': totalWordsSubmitted,
        'gamesPlayed': gamesPlayed,
        'topScores': topScores.map((e) => e.toJson()).toList(),
        'topLongestWords': topLongestWords.map((e) => e.toJson()).toList(),
        'topScoringWords': topScoringWords.map((e) => e.toJson()).toList(),
      };

  factory PlayerStats.fromJson(Map<String, dynamic> json) => PlayerStats(
        highScore: json['highScore'] as int? ?? 0,
        highestLevel: json['highestLevel'] as int? ?? 1,
        bestWord: json['bestWord'] as String? ?? '',
        bestWordScore: json['bestWordScore'] as int? ?? 0,
        longestWord: json['longestWord'] as String? ?? '',
        totalWordsSubmitted: json['totalWordsSubmitted'] as int? ?? 0,
        gamesPlayed: json['gamesPlayed'] as int? ?? 0,
        topScores: (json['topScores'] as List<dynamic>? ?? [])
            .map((e) => HighScoreEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
        topLongestWords: (json['topLongestWords'] as List<dynamic>? ?? [])
            .map((e) => WordRecordEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
        topScoringWords: (json['topScoringWords'] as List<dynamic>? ?? [])
            .map((e) => WordRecordEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class StorageService {
  static const _langKey = 'bookmaxx_language_v1';

  String _statsKeyFor(GameLanguage lang) => lang == GameLanguage.ru
      ? 'bookworm_player_stats_ru_v1'
      : 'bookworm_player_stats_v1';

  String _savedGameKeyFor(GameLanguage lang) => lang == GameLanguage.ru
      ? 'bookworm_saved_game_ru_v1'
      : 'bookworm_saved_game_v1';

  SharedPreferences? _prefs;

  Future<SharedPreferences> _getPrefs() async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  Future<GameLanguage> loadLanguage() async {
    try {
      final prefs = await _getPrefs();
      return GameLanguageX.fromCode(prefs.getString(_langKey));
    } catch (_) {
      return GameLanguage.en;
    }
  }

  Future<void> saveLanguage(GameLanguage lang) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setString(_langKey, lang.code);
    } catch (_) {
      // Ignore storage errors gracefully.
    }
  }

  Future<PlayerStats> loadStats(GameLanguage lang) async {
    try {
      final prefs = await _getPrefs();
      final raw = prefs.getString(_statsKeyFor(lang));
      if (raw == null) return const PlayerStats();
      return PlayerStats.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const PlayerStats();
    }
  }

  Future<void> saveStats(GameLanguage lang, PlayerStats stats) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setString(_statsKeyFor(lang), jsonEncode(stats.toJson()));
    } catch (_) {
      // Ignore storage errors gracefully.
    }
  }

  Future<Map<String, dynamic>?> loadSavedGame(GameLanguage lang) async {
    try {
      final prefs = await _getPrefs();
      final raw = prefs.getString(_savedGameKeyFor(lang));
      if (raw == null) return null;
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveGame(GameLanguage lang, Map<String, dynamic> snapshot) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setString(_savedGameKeyFor(lang), jsonEncode(snapshot));
    } catch (_) {
      // Ignore storage errors gracefully.
    }
  }

  Future<void> clearSavedGame(GameLanguage lang) async {
    try {
      final prefs = await _getPrefs();
      await prefs.remove(_savedGameKeyFor(lang));
    } catch (_) {
      // Ignore storage errors gracefully.
    }
  }
}
