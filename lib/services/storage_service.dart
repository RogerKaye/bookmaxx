import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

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
  static const _statsKey = 'bookworm_player_stats_v1';
  static const _savedGameKey = 'bookworm_saved_game_v1';

  SharedPreferences? _prefs;

  Future<SharedPreferences> _getPrefs() async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  Future<PlayerStats> loadStats() async {
    try {
      final prefs = await _getPrefs();
      final raw = prefs.getString(_statsKey);
      if (raw == null) return const PlayerStats();
      return PlayerStats.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const PlayerStats();
    }
  }

  Future<void> saveStats(PlayerStats stats) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setString(_statsKey, jsonEncode(stats.toJson()));
    } catch (_) {
      // Ignore storage errors gracefully.
    }
  }

  Future<Map<String, dynamic>?> loadSavedGame() async {
    try {
      final prefs = await _getPrefs();
      final raw = prefs.getString(_savedGameKey);
      if (raw == null) return null;
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveGame(Map<String, dynamic> snapshot) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setString(_savedGameKey, jsonEncode(snapshot));
    } catch (_) {
      // Ignore storage errors gracefully.
    }
  }

  Future<void> clearSavedGame() async {
    try {
      final prefs = await _getPrefs();
      await prefs.remove(_savedGameKey);
    } catch (_) {
      // Ignore storage errors gracefully.
    }
  }
}
