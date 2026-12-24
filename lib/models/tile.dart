import 'dart:math';
import 'language.dart';

enum TileKind {
  normal,
  green, // 5-letter reward: 1.5x
  gold, // 6-letter reward: 2.0x
  sapphire, // 7-letter reward: 2.5x
  diamond, // 8+ letter reward: 3.0x
  burning, // Fire tile: burns down 1 tile per turn; game over if uncleared at bottom
}

extension TileKindX on TileKind {
  bool get isBonus =>
      this == TileKind.green ||
      this == TileKind.gold ||
      this == TileKind.sapphire ||
      this == TileKind.diamond;

  bool get isBurning => this == TileKind.burning;

  double get multiplier {
    switch (this) {
      case TileKind.green:
        return 1.5;
      case TileKind.gold:
        return 2.0;
      case TileKind.sapphire:
        return 2.5;
      case TileKind.diamond:
        return 3.0;
      case TileKind.normal:
      case TileKind.burning:
        return 1.0;
    }
  }

  String get badgeLabel {
    switch (this) {
      case TileKind.green:
        return '1.5×';
      case TileKind.gold:
        return '2×';
      case TileKind.sapphire:
        return '2.5×';
      case TileKind.diamond:
        return '3×';
      case TileKind.burning:
        return 'FIRE';
      case TileKind.normal:
        return '';
    }
  }

  String get displayName {
    switch (this) {
      case TileKind.green:
        return 'Emerald';
      case TileKind.gold:
        return 'Gold';
      case TileKind.sapphire:
        return 'Sapphire';
      case TileKind.diamond:
        return 'Diamond';
      case TileKind.burning:
        return 'Burning';
      case TileKind.normal:
        return 'Normal';
    }
  }
}

class GridPos {
  final int col;
  final int row;

  const GridPos(this.col, this.row);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GridPos && col == other.col && row == other.row;

  @override
  int get hashCode => Object.hash(col, row);

  @override
  String toString() => '($col, $row)';

  Map<String, dynamic> toJson() => {'c': col, 'r': row};

  factory GridPos.fromJson(Map<String, dynamic> json) =>
      GridPos(json['c'] as int, json['r'] as int);
}

class BoardTile {
  final int id;
  final String letter; // 'A'..'Z', 'Qu', or Cyrillic 'А'..'Я'
  final TileKind kind;
  final bool justSpawned; // Newly dropped burning tiles don't burn on turn 0

  const BoardTile({
    required this.id,
    required this.letter,
    this.kind = TileKind.normal,
    this.justSpawned = false,
  });

  /// String contributed to the spelled word (uppercase, e.g. 'QU' for 'Qu').
  String get wordLetters => letter.toUpperCase();

  /// Base point value for this letter.
  int get points => LetterBag.pointsFor(letter);

  BoardTile copyWith({
    int? id,
    String? letter,
    TileKind? kind,
    bool? justSpawned,
  }) {
    return BoardTile(
      id: id ?? this.id,
      letter: letter ?? this.letter,
      kind: kind ?? this.kind,
      justSpawned: justSpawned ?? this.justSpawned,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'l': letter,
        'k': kind.name,
        'js': justSpawned,
      };

  factory BoardTile.fromJson(Map<String, dynamic> json) {
    final kindName = json['k'] as String? ?? 'normal';
    final kind = TileKind.values.firstWhere(
      (k) => k.name == kindName,
      orElse: () => TileKind.normal,
    );
    return BoardTile(
      id: json['id'] as int,
      letter: json['l'] as String,
      kind: kind,
      justSpawned: json['js'] as bool? ?? false,
    );
  }
}

/// Letter point values and balanced frequencies for English and Russian (Cyrillic).
class LetterBag {
  static const Map<String, int> englishPoints = {
    'A': 1,
    'E': 1,
    'I': 1,
    'O': 1,
    'U': 1,
    'L': 1,
    'N': 1,
    'R': 1,
    'S': 1,
    'T': 1,
    'D': 2,
    'G': 2,
    'B': 3,
    'C': 3,
    'M': 3,
    'P': 3,
    'F': 4,
    'H': 4,
    'V': 4,
    'W': 4,
    'Y': 4,
    'K': 5,
    'J': 8,
    'X': 8,
    'Qu': 10,
    'Z': 10,
  };

  /// Classic Russian Эрудит / Scrabble point scale (Ё folded into Е).
  static const Map<String, int> russianPoints = {
    'О': 1,
    'Е': 1,
    'А': 1,
    'И': 1,
    'Н': 1,
    'Т': 1,
    'С': 1,
    'Р': 1,
    'В': 1,
    'Л': 1,
    'К': 2,
    'М': 2,
    'Д': 2,
    'П': 2,
    'У': 2,
    'Я': 3,
    'Б': 3,
    'Г': 3,
    'Ь': 3,
    'Ч': 3,
    'Ы': 3,
    'Й': 4,
    'З': 4,
    'Ж': 4,
    'Х': 4,
    'Ю': 5,
    'Ш': 5,
    'Ц': 5,
    'Щ': 5,
    'Э': 8,
    'Ф': 8,
    'Ъ': 10,
  };

  /// Balanced English tile weights (~41% vowels).
  static const Map<String, int> _englishWeights = {
    'E': 13,
    'A': 10,
    'I': 9,
    'O': 8,
    'T': 8,
    'N': 7,
    'R': 7,
    'S': 7,
    'L': 5,
    'U': 5,
    'D': 4,
    'C': 4,
    'M': 3,
    'P': 3,
    'G': 3,
    'H': 3,
    'B': 2,
    'F': 2,
    'W': 2,
    'Y': 2,
    'K': 2,
    'V': 2,
    'J': 1,
    'X': 1,
    'Qu': 1,
    'Z': 1,
  };

  /// Playability-tuned Russian tile weights (~42% vowels, ~91% high-combo core
  /// letters, rare/sticky letters cut in half, and Ъ omitted from random spawns).
  static const Map<String, int> _russianWeights = {
    'О': 16,
    'А': 16,
    'Е': 15,
    'И': 13,
    'Н': 11,
    'Т': 11,
    'С': 10,
    'Р': 10,
    'К': 9,
    'Л': 8,
    'В': 8,
    'Д': 7,
    'М': 7,
    'П': 7,
    'У': 7,
    'Б': 4,
    'Г': 4,
    'З': 4,
    'Я': 4,
    'Ч': 2,
    'Ь': 2,
    'Ы': 2,
    'Ж': 2,
    'Х': 2,
    'Ш': 2,
    'Й': 2,
    'Ю': 2,
    'Ц': 1,
    'Щ': 1,
    'Ф': 1,
    'Э': 1,
  };

  static const Set<String> englishVowels = {'A', 'E', 'I', 'O', 'U'};
  static const Set<String> russianVowels = {
    'А',
    'Е',
    'И',
    'О',
    'У',
    'Ы',
    'Э',
    'Ю',
    'Я',
  };

  static final List<String> _englishPool = _buildPool(_englishWeights);
  static final List<String> _russianPool = _buildPool(_russianWeights);

  static List<String> _buildPool(Map<String, int> weights) {
    final list = <String>[];
    weights.forEach((letter, weight) {
      for (var i = 0; i < weight; i++) {
        list.add(letter);
      }
    });
    return list;
  }

  static bool isVowel(String letter, GameLanguage language) {
    final up = letter.toUpperCase();
    return language == GameLanguage.ru
        ? russianVowels.contains(up)
        : englishVowels.contains(up);
  }

  static int pointsFor(String letter) {
    final up = letter.toUpperCase();
    return englishPoints[letter] ??
        englishPoints[up] ??
        russianPoints[up] ??
        1;
  }

  static String randomLetter(
    Random rng, {
    GameLanguage language = GameLanguage.en,
    bool forceVowel = false,
  }) {
    if (language == GameLanguage.ru) {
      if (forceVowel) {
        const ruVowelPool = [
          'О', 'О', 'О', 'А', 'А', 'А', 'Е', 'Е', 'Е',
          'И', 'И', 'У', 'Я',
        ];
        return ruVowelPool[rng.nextInt(ruVowelPool.length)];
      }
      return _russianPool[rng.nextInt(_russianPool.length)];
    }

    if (forceVowel) {
      const enVowelPool = ['A', 'A', 'E', 'E', 'E', 'I', 'I', 'O', 'O', 'U'];
      return enVowelPool[rng.nextInt(enVowelPool.length)];
    }
    return _englishPool[rng.nextInt(_englishPool.length)];
  }
}

class ScoreBreakdown {
  final int letterPoints;
  final int lengthMultiplier;
  final double bonusMultiplier;
  final bool isBonusWord;
  final int extinguishBonus;
  final int totalPoints;
  final TileKind? spawnedBonusTile;

  const ScoreBreakdown({
    required this.letterPoints,
    required this.lengthMultiplier,
    required this.bonusMultiplier,
    required this.isBonusWord,
    required this.extinguishBonus,
    required this.totalPoints,
    required this.spawnedBonusTile,
  });

  static const empty = ScoreBreakdown(
    letterPoints: 0,
    lengthMultiplier: 0,
    bonusMultiplier: 1.0,
    isBonusWord: false,
    extinguishBonus: 0,
    totalPoints: 0,
    spawnedBonusTile: null,
  );
}

class ConsumedTileEvent {
  final int eventId;
  final GridPos pos;
  final String letter;
  final int points;
  final TileKind kind;

  const ConsumedTileEvent({
    required this.eventId,
    required this.pos,
    required this.letter,
    required this.points,
    required this.kind,
  });
}

class WordSubmissionResult {
  final String word;
  final ScoreBreakdown breakdown;
  final int burningCleared;
  final bool leveledUp;
  final int previousLevel;
  final int newLevel;
  final String levelBestWord;
  final int levelBestWordScore;
  final String levelLongestWord;
  final bool triggeredGameOver;
  final bool matchedBonusWord;
  final bool hintEarned;

  const WordSubmissionResult({
    required this.word,
    required this.breakdown,
    required this.burningCleared,
    required this.leveledUp,
    required this.previousLevel,
    required this.newLevel,
    required this.levelBestWord,
    required this.levelBestWordScore,
    required this.levelLongestWord,
    required this.triggeredGameOver,
    required this.matchedBonusWord,
    this.hintEarned = false,
  });
}
