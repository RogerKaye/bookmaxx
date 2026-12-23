import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/language.dart';

class PlayerStats {
  final int highScore;
  final int highestLevel;
  final String bestWord;
  final int bestWordScore;
  final String longestWord;
  final int totalWordsSubmitted;
  final int gamesPlayed;

  const PlayerStats({
    this.highScore = 0,
    this.highestLevel = 1,
    this.bestWord = '',
    this.bestWordScore = 0,
    this.longestWord = '',
    this.totalWordsSubmitted = 0,
    this.gamesPlayed = 0,
  });

  PlayerStats copyWith({
    int? highScore,
    int? highestLevel,
    String? bestWord,
    int? bestWordScore,
    String? longestWord,
    int? totalWordsSubmitted,
    int? gamesPlayed,
  }) {
    return PlayerStats(
      highScore: highScore ?? this.highScore,
      highestLevel: highestLevel ?? this.highestLevel,
      bestWord: bestWord ?? this.bestWord,
      bestWordScore: bestWordScore ?? this.bestWordScore,
      longestWord: longestWord ?? this.longestWord,
      totalWordsSubmitted: totalWordsSubmitted ?? this.totalWordsSubmitted,
      gamesPlayed: gamesPlayed ?? this.gamesPlayed,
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
      };

  factory PlayerStats.fromJson(Map<String, dynamic> json) => PlayerStats(
        highScore: json['highScore'] as int? ?? 0,
        highestLevel: json['highestLevel'] as int? ?? 1,
        bestWord: json['bestWord'] as String? ?? '',
        bestWordScore: json['bestWordScore'] as int? ?? 0,
        longestWord: json['longestWord'] as String? ?? '',
        totalWordsSubmitted: json['totalWordsSubmitted'] as int? ?? 0,
        gamesPlayed: json['gamesPlayed'] as int? ?? 0,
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
