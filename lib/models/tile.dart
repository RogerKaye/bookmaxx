import 'dart:math';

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
  final String letter; // 'A'..'Z' or 'Qu'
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

/// Letter point values and balanced English letter frequencies modeled after
/// Bookworm Deluxe so boards always have plenty of vowels and playable combos.
class LetterBag {
  static const Map<String, int> letterPoints = {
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

  /// Weighted distribution tuned for fun word generation (approx 41% vowels).
  static const Map<String, int> _weights = {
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

  static const Set<String> vowels = {'A', 'E', 'I', 'O', 'U'};

  static final List<String> _weightedPool = _buildPool();

  static List<String> _buildPool() {
    final list = <String>[];
    _weights.forEach((letter, weight) {
      for (var i = 0; i < weight; i++) {
        list.add(letter);
      }
    });
    return list;
  }

  static int pointsFor(String letter) {
    return letterPoints[letter] ?? letterPoints[letter.toUpperCase()] ?? 1;
  }

  static String randomLetter(Random rng, {bool forceVowel = false}) {
    if (forceVowel) {
      const vowelPool = ['A', 'A', 'E', 'E', 'E', 'I', 'I', 'O', 'O', 'U'];
      return vowelPool[rng.nextInt(vowelPool.length)];
    }
    return _weightedPool[rng.nextInt(_weightedPool.length)];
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

class WordSubmissionResult {
  final String word;
  final ScoreBreakdown breakdown;
  final int burningCleared;
  final bool leveledUp;
  final int newLevel;
  final bool triggeredGameOver;
  final bool matchedBonusWord;

  const WordSubmissionResult({
    required this.word,
    required this.breakdown,
    required this.burningCleared,
    required this.leveledUp,
    required this.newLevel,
    required this.triggeredGameOver,
    required this.matchedBonusWord,
  });
}
