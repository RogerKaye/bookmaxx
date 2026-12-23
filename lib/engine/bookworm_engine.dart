import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/tile.dart';
import '../services/dictionary_service.dart';
import '../services/storage_service.dart';

class RecentWordEntry {
  final String word;
  final int points;
  final bool wasBonusWord;

  const RecentWordEntry({
    required this.word,
    required this.points,
    this.wasBonusWord = false,
  });

  Map<String, dynamic> toJson() => {
        'w': word,
        'p': points,
        'b': wasBonusWord,
      };

  factory RecentWordEntry.fromJson(Map<String, dynamic> json) =>
      RecentWordEntry(
        word: json['w'] as String,
        points: json['p'] as int,
        wasBonusWord: json['b'] as bool? ?? false,
      );
}

/// Core Bookworm Deluxe game engine.
///
/// Grid geometry:
/// - 7 columns (0..6)
/// - Even columns (0, 2, 4, 6) hold 7 tiles (rows 0..6), shifted down by 0.5 tile.
/// - Odd columns (1, 3, 5) hold 8 tiles (rows 0..7).
/// - Total: 52 tiles on screen.
class BookwormEngine extends ChangeNotifier {
  static const int numCols = 7;

  static int rowsInCol(int col) => col.isEven ? 7 : 8;

  final DictionaryService dictionary;
  final StorageService? storage;
  final Random _rng;

  List<List<BoardTile>> _columns = [];
  final List<GridPos> _selected = [];
  int _nextTileId = 1;

  int _score = 0;
  int _level = 1;
  int _wordsMade = 0;
  int _turnsSinceLastBurn = 0;
  int _scramblesUsed = 0;
  String _bonusWord = 'BOOKS';
  int _bonusWordsCompleted = 0;
  bool _isGameOver = false;
  GridPos? _gameOverTilePos;
  List<RecentWordEntry> _recentWords = [];
  PlayerStats _stats = const PlayerStats();

  // Session records
  String _sessionBestWord = '';
  int _sessionBestWordScore = 0;
  String _sessionLongestWord = '';

  BookwormEngine({
    required this.dictionary,
    this.storage,
    Random? random,
  }) : _rng = random ?? Random();

  // --- Public getters ---

  List<List<BoardTile>> get columns => _columns;
  List<GridPos> get selected => List.unmodifiable(_selected);
  int get score => _score;
  int get level => _level;
  int get wordsMade => _wordsMade;
  int get scramblesUsed => _scramblesUsed;
  String get bonusWord => _bonusWord;
  int get bonusWordsCompleted => _bonusWordsCompleted;
  bool get isGameOver => _isGameOver;
  GridPos? get gameOverTilePos => _gameOverTilePos;
  List<RecentWordEntry> get recentWords => List.unmodifiable(_recentWords);
  PlayerStats get stats => _stats;
  String get sessionBestWord => _sessionBestWord;
  int get sessionBestWordScore => _sessionBestWordScore;
  String get sessionLongestWord => _sessionLongestWord;

  bool get hasBoard => _columns.length == numCols;

  BoardTile tileAt(GridPos pos) => _columns[pos.col][pos.row];

  bool isValidPos(GridPos pos) =>
      pos.col >= 0 &&
      pos.col < numCols &&
      pos.row >= 0 &&
      pos.row < rowsInCol(pos.col);

  /// Returns whether two grid positions are adjacent in the 6-neighbor hex grid.
  static bool areAdjacent(GridPos a, GridPos b) {
    if (a == b) return false;
    final dc = b.col - a.col;
    final dr = b.row - a.row;

    if (dc == 0) {
      return dr == -1 || dr == 1;
    }
    if (dc == -1 || dc == 1) {
      if (a.col.isEven) {
        // Even col (y = row + 1.0) touches odd col (y = r' + 0.5) at r' = row or row + 1
        return dr == 0 || dr == 1;
      } else {
        // Odd col (y = row + 0.5) touches even col (y = r' + 1.0) at r' = row - 1 or row
        return dr == -1 || dr == 0;
      }
    }
    return false;
  }

  static List<GridPos> neighborsOf(GridPos pos) {
    final result = <GridPos>[];
    final candidates = pos.col.isEven
        ? [
            GridPos(pos.col, pos.row - 1),
            GridPos(pos.col, pos.row + 1),
            GridPos(pos.col - 1, pos.row),
            GridPos(pos.col - 1, pos.row + 1),
            GridPos(pos.col + 1, pos.row),
            GridPos(pos.col + 1, pos.row + 1),
          ]
        : [
            GridPos(pos.col, pos.row - 1),
            GridPos(pos.col, pos.row + 1),
            GridPos(pos.col - 1, pos.row - 1),
            GridPos(pos.col - 1, pos.row),
            GridPos(pos.col + 1, pos.row - 1),
            GridPos(pos.col + 1, pos.row),
          ];

    for (final c in candidates) {
      if (c.col >= 0 &&
          c.col < numCols &&
          c.row >= 0 &&
          c.row < rowsInCol(c.col)) {
        result.add(c);
      }
    }
    return result;
  }

  /// Current selected word string (uppercase).
  String get currentWord {
    if (_selected.isEmpty || !hasBoard) return '';
    final buffer = StringBuffer();
    for (final pos in _selected) {
      buffer.write(tileAt(pos).wordLetters);
    }
    return buffer.toString();
  }

  bool get isCurrentWordValid {
    final word = currentWord;
    if (word.length < 3) return false;
    return dictionary.isValidWord(word);
  }

  bool get hasDangerBurningTile {
    if (!hasBoard) return false;
    for (var col = 0; col < numCols; col++) {
      final bottomRow = rowsInCol(col) - 1;
      if (_columns[col][bottomRow].kind == TileKind.burning) {
        return true;
      }
    }
    return false;
  }

  int get burningTileCount {
    if (!hasBoard) return 0;
    var count = 0;
    for (final col in _columns) {
      for (final t in col) {
        if (t.kind == TileKind.burning) count++;
      }
    }
    return count;
  }

  /// Score required to reach [targetLevel].
  static int scoreForLevel(int targetLevel) {
    if (targetLevel <= 1) return 0;
    // Level 2: 1200, Level 3: 3200, Level 4: 6000, Level 5: 9600, etc.
    final n = targetLevel - 1;
    return n * 800 + n * n * 400;
  }

  int get currentLevelFloor => scoreForLevel(_level);
  int get nextLevelThreshold => scoreForLevel(_level + 1);

  double get levelProgress {
    final span = nextLevelThreshold - currentLevelFloor;
    if (span <= 0) return 1.0;
    return ((_score - currentLevelFloor) / span).clamp(0.0, 1.0);
  }

  /// Calculates the live score breakdown for the currently selected tiles.
  ScoreBreakdown get currentScoreBreakdown {
    if (_selected.isEmpty || !hasBoard) return ScoreBreakdown.empty;
    return calculateScore(_selected.map(tileAt).toList(), currentWord);
  }

  ScoreBreakdown calculateScore(List<BoardTile> tiles, String word) {
    if (tiles.isEmpty) return ScoreBreakdown.empty;

    var letterPts = 0;
    var bonusMult = 1.0;
    var burningCount = 0;

    for (final t in tiles) {
      letterPts += t.points;
      if (t.kind.isBonus) {
        bonusMult *= t.kind.multiplier;
      }
      if (t.kind == TileKind.burning) {
        burningCount++;
      }
    }

    final len = word.length;
    final lengthMult = _lengthMultiplierFor(len);
    final matchesBonus = len >= 3 && word == _bonusWord;

    var rawWordScore = (letterPts * lengthMult * bonusMult).round();
    if (matchesBonus) {
      rawWordScore = (rawWordScore * 3) + (250 * _level);
    }

    final extinguishBonus = burningCount * (120 + (_level - 1) * 30);
    final total = len >= 3 ? rawWordScore + extinguishBonus : 0;

    return ScoreBreakdown(
      letterPoints: letterPts,
      lengthMultiplier: lengthMult,
      bonusMultiplier: bonusMult,
      isBonusWord: matchesBonus,
      extinguishBonus: extinguishBonus,
      totalPoints: total,
      spawnedBonusTile: bonusTileRewardForLength(len),
    );
  }

  static int _lengthMultiplierFor(int len) {
    if (len < 3) return 0;
    switch (len) {
      case 3:
        return 10;
      case 4:
        return 20;
      case 5:
        return 35;
      case 6:
        return 55;
      case 7:
        return 80;
      default:
        return 110 + (len - 8) * 35;
    }
  }

  static TileKind? bonusTileRewardForLength(int len) {
    if (len >= 8) return TileKind.diamond;
    if (len == 7) return TileKind.sapphire;
    if (len == 6) return TileKind.gold;
    if (len == 5) return TileKind.green;
    return null;
  }

  // --- Initialization & Persistence ---

  Future<void> initialize() async {
    if (storage != null) {
      _stats = await storage!.loadStats();
      final saved = await storage!.loadSavedGame();
      if (saved != null && _tryRestoreSnapshot(saved)) {
        notifyListeners();
        return;
      }
    }
    startNewGame(recordPreviousAsPlayed: false);
  }

  void startNewGame({bool recordPreviousAsPlayed = true}) {
    if (recordPreviousAsPlayed && _wordsMade > 0) {
      _stats = _stats.copyWith(gamesPlayed: _stats.gamesPlayed + 1);
      storage?.saveStats(_stats);
    }

    _selected.clear();
    _score = 0;
    _level = 1;
    _wordsMade = 0;
    _turnsSinceLastBurn = 0;
    _scramblesUsed = 0;
    _bonusWordsCompleted = 0;
    _isGameOver = false;
    _gameOverTilePos = null;
    _recentWords = [];
    _sessionBestWord = '';
    _sessionBestWordScore = 0;
    _sessionLongestWord = '';

    _generateFreshBoard();
    _pickNextBonusWord();

    notifyListeners();
    _persistState();
  }

  void _generateFreshBoard() {
    _columns = List.generate(numCols, (col) {
      final count = rowsInCol(col);
      return List.generate(count, (_) => _createRandomTile());
    });
    _ensureHealthyVowelBalance();
  }

  BoardTile _createRandomTile({TileKind kind = TileKind.normal}) {
    // Keep overall vowel ratio healthy (~36-44%)
    final letter = LetterBag.randomLetter(_rng);
    return BoardTile(
      id: _nextTileId++,
      letter: letter,
      kind: kind,
      justSpawned: kind == TileKind.burning,
    );
  }

  void _ensureHealthyVowelBalance() {
    var vowelCount = 0;
    for (final col in _columns) {
      for (final tile in col) {
        if (LetterBag.vowels.contains(tile.letter)) vowelCount++;
      }
    }
    // Guarantee at least 17 vowels (~33%) on a fresh board
    var attempts = 0;
    while (vowelCount < 17 && attempts < 40) {
      attempts++;
      final c = _rng.nextInt(numCols);
      final r = _rng.nextInt(rowsInCol(c));
      final t = _columns[c][r];
      if (!LetterBag.vowels.contains(t.letter) && t.kind == TileKind.normal) {
        _columns[c][r] = t.copyWith(
          letter: LetterBag.randomLetter(_rng, forceVowel: true),
        );
        vowelCount++;
      }
    }
  }

  void _pickNextBonusWord() {
    final allLetters = <String>[];
    for (final col in _columns) {
      for (final tile in col) {
        allLetters.add(tile.wordLetters);
      }
    }
    _bonusWord = dictionary.pickBonusWord(
      level: _level,
      boardLetters: allLetters,
      rng: _rng,
      exclude: _bonusWord,
    );
  }

  // --- Tile Selection (Tap & Drag) ---

  /// Taps a tile:
  /// - If tapping the last selected tile: removes it (unless [doubleTapSubmits] is handled in UI).
  /// - If tapping an earlier selected tile: backtracks selection to that tile.
  /// - If adjacent to the last selected tile: appends it.
  /// - If not adjacent: starts a new selection with this tile.
  /// Returns true if selection changed.
  bool tapTile(GridPos pos) {
    if (_isGameOver || !isValidPos(pos)) return false;

    final existingIdx = _selected.indexOf(pos);
    if (existingIdx != -1) {
      if (existingIdx == _selected.length - 1) {
        _selected.removeLast();
      } else {
        _selected.removeRange(existingIdx + 1, _selected.length);
      }
      notifyListeners();
      return true;
    }

    if (_selected.isEmpty) {
      _selected.add(pos);
      notifyListeners();
      return true;
    }

    if (areAdjacent(_selected.last, pos)) {
      _selected.add(pos);
      notifyListeners();
      return true;
    }

    // Non-adjacent tap starts a fresh selection immediately
    _selected
      ..clear()
      ..add(pos);
    notifyListeners();
    return true;
  }

  /// Handles continuous finger dragging across tiles.
  /// - Appends if adjacent & unselected.
  /// - Backtracks 1 step if dragging back onto the second-to-last tile.
  /// Returns true if selection changed (so UI can trigger light haptic).
  bool dragEnterTile(GridPos pos) {
    if (_isGameOver || !isValidPos(pos)) return false;

    if (_selected.isEmpty) {
      _selected.add(pos);
      notifyListeners();
      return true;
    }

    if (_selected.last == pos) return false;

    // Smooth backtrack if dragging back onto the previous tile
    if (_selected.length >= 2 && _selected[_selected.length - 2] == pos) {
      _selected.removeLast();
      notifyListeners();
      return true;
    }

    // Ignore already selected tiles further back
    if (_selected.contains(pos)) return false;

    if (areAdjacent(_selected.last, pos)) {
      _selected.add(pos);
      notifyListeners();
      return true;
    }

    return false;
  }

  void clearSelection() {
    if (_selected.isEmpty) return;
    _selected.clear();
    notifyListeners();
  }

  // --- Word Submission & Turn Resolution ---

  /// Submits the currently selected word if valid.
  /// Returns null if the word is invalid or game is over.
  WordSubmissionResult? submitCurrentWord() {
    if (_isGameOver || !isCurrentWordValid) return null;

    final word = currentWord;
    final selectedTiles = _selected.map(tileAt).toList();
    final breakdown = calculateScore(selectedTiles, word);
    final burningCleared =
        selectedTiles.where((t) => t.kind == TileKind.burning).length;

    // 1. Update score & level
    _score += breakdown.totalPoints;
    _wordsMade++;
    final previousLevel = _level;
    while (_score >= scoreForLevel(_level + 1)) {
      _level++;
    }
    final leveledUp = _level > previousLevel;

    // 2. Track recent words & records
    _recentWords.insert(
      0,
      RecentWordEntry(
        word: word,
        points: breakdown.totalPoints,
        wasBonusWord: breakdown.isBonusWord,
      ),
    );
    if (_recentWords.length > 25) {
      _recentWords.removeLast();
    }

    if (breakdown.totalPoints > _sessionBestWordScore) {
      _sessionBestWordScore = breakdown.totalPoints;
      _sessionBestWord = word;
    }
    if (word.length > _sessionLongestWord.length) {
      _sessionLongestWord = word;
    }

    _updateStats(word, breakdown.totalPoints);

    // 3. Remove selected tiles and drop replacement tiles from top
    final selectedSet = _selected.toSet();
    final affectedCols = <int>[];

    for (var col = 0; col < numCols; col++) {
      final kept = <BoardTile>[];
      var removedInCol = 0;
      for (var row = 0; row < _columns[col].length; row++) {
        if (selectedSet.contains(GridPos(col, row))) {
          removedInCol++;
        } else {
          kept.add(_columns[col][row]);
        }
      }

      if (removedInCol > 0) {
        affectedCols.add(col);
        final newTiles = List.generate(
          removedInCol,
          (_) => _createBalancedTile(),
        );
        _columns[col] = [...newTiles, ...kept];
      }
    }

    _selected.clear();

    // 4. Spawn Bonus Multiplier tile (Green/Gold/Sapphire/Diamond) for 5+ letter words
    if (breakdown.spawnedBonusTile != null && affectedCols.isNotEmpty) {
      final targetCol = affectedCols[_rng.nextInt(affectedCols.length)];
      // Place it at the top replacement tile in that column
      final topTile = _columns[targetCol][0];
      _columns[targetCol][0] = topTile.copyWith(
        kind: breakdown.spawnedBonusTile!,
        justSpawned: false,
      );
    }

    // 5. Bonus Word reward: extinguish 1 burning tile (if any) & pick next Bonus Word
    if (breakdown.isBonusWord) {
      _bonusWordsCompleted++;
      _extinguishLowestBurningTile();
      _pickNextBonusWord();
    }

    // 6. Advance existing burning tiles downward (burning through tile below!)
    final burnedOutPos = _advanceBurningTiles();
    if (burnedOutPos != null) {
      _isGameOver = true;
      _gameOverTilePos = burnedOutPos;
      _stats = _stats.copyWith(gamesPlayed: _stats.gamesPlayed + 1);
      storage?.saveStats(_stats);
      storage?.clearSavedGame();
    } else {
      // 7. Potentially spawn a new burning tile at the top of a column
      _maybeSpawnBurningTile(wordLength: word.length, affectedCols: affectedCols);
    }

    notifyListeners();
    if (!_isGameOver) {
      _persistState();
    }

    return WordSubmissionResult(
      word: word,
      breakdown: breakdown,
      burningCleared: burningCleared,
      leveledUp: leveledUp,
      newLevel: _level,
      triggeredGameOver: _isGameOver,
      matchedBonusWord: breakdown.isBonusWord,
    );
  }

  /// Creates a new tile while gently keeping board vowel ratio balanced.
  BoardTile _createBalancedTile() {
    var vowels = 0;
    var count = 0;
    for (final col in _columns) {
      for (final t in col) {
        count++;
        if (LetterBag.vowels.contains(t.letter)) vowels++;
      }
    }
    final vowelRatio = count == 0 ? 0.38 : vowels / count;
    final forceVowel = vowelRatio < 0.30 && _rng.nextDouble() < 0.65;
    return BoardTile(
      id: _nextTileId++,
      letter: LetterBag.randomLetter(_rng, forceVowel: forceVowel),
    );
  }

  void _extinguishLowestBurningTile() {
    GridPos? lowest;
    var maxDepthRatio = -1.0;
    for (var col = 0; col < numCols; col++) {
      final h = rowsInCol(col);
      for (var row = 0; row < h; row++) {
        if (_columns[col][row].kind == TileKind.burning) {
          final ratio = row / (h - 1);
          if (ratio > maxDepthRatio) {
            maxDepthRatio = ratio;
            lowest = GridPos(col, row);
          }
        }
      }
    }
    if (lowest != null) {
      final t = _columns[lowest.col][lowest.row];
      _columns[lowest.col][lowest.row] = t.copyWith(
        kind: TileKind.normal,
        justSpawned: false,
      );
    }
  }

  /// Advances every non-newly-spawned burning tile down by burning through
  /// the tile directly beneath it. If any active burning tile was already on
  /// the bottom row, returns its GridPos to trigger Game Over.
  GridPos? _advanceBurningTiles() {
    GridPos? gameOverAt;

    for (var col = 0; col < numCols; col++) {
      final height = rowsInCol(col);
      final toDestroy = <int>{};

      for (var row = 0; row < height; row++) {
        final tile = _columns[col][row];
        if (tile.kind != TileKind.burning) continue;

        if (tile.justSpawned) {
          // Clear the grace flag; it will start burning downward next turn
          _columns[col][row] = tile.copyWith(justSpawned: false);
          continue;
        }

        if (row == height - 1) {
          // Burning tile reached the bottom and wasn't cleared -> Game Over!
          gameOverAt ??= GridPos(col, row);
        } else if (_columns[col][row + 1].kind != TileKind.burning) {
          toDestroy.add(row + 1);
        }
      }

      if (toDestroy.isNotEmpty) {
        final kept = <BoardTile>[];
        for (var row = 0; row < height; row++) {
          if (!toDestroy.contains(row)) {
            kept.add(_columns[col][row]);
          }
        }
        final replacement = List.generate(
          toDestroy.length,
          (_) => _createBalancedTile(),
        );
        _columns[col] = [...replacement, ...kept];
      }
    }

    return gameOverAt;
  }

  void _maybeSpawnBurningTile({
    required int wordLength,
    required List<int> affectedCols,
  }) {
    _turnsSinceLastBurn++;

    // Gentle grace period on very first 3 words of a new game
    if (_wordsMade < 4) return;

    // Limit max simultaneous burning tiles so the board stays fair & playable
    final maxFires = min(4, 1 + (_level ~/ 2));
    if (burningTileCount >= maxFires) return;

    // Classic Bookworm feel: 3-letter words invite burning tiles more quickly;
    // 5+ letter words give you breathing room!
    var chance = 0.14 + (_level - 1) * 0.045;
    if (wordLength == 3) {
      chance += 0.18;
    } else if (wordLength == 4) {
      chance += 0.04;
    } else if (wordLength >= 5) {
      chance -= 0.10;
    }

    // Guarantee periodic excitement if many turns pass without a fire
    if (_turnsSinceLastBurn >= max(4, 9 - _level)) {
      chance = 0.85;
    }

    chance = chance.clamp(0.05, 0.90);
    if (_rng.nextDouble() > chance) return;

    // Pick a column whose top tile is normal (preferring columns without an active fire)
    final candidateCols = <int>[];
    final fallbackCols = <int>[];

    for (var col = 0; col < numCols; col++) {
      final top = _columns[col][0];
      if (top.kind != TileKind.normal) continue;
      final hasFire = _columns[col].any((t) => t.kind == TileKind.burning);
      if (!hasFire) {
        candidateCols.add(col);
      } else {
        fallbackCols.add(col);
      }
    }

    final pool = candidateCols.isNotEmpty ? candidateCols : fallbackCols;
    if (pool.isEmpty) return;

    final chosenCol = pool[_rng.nextInt(pool.length)];
    final top = _columns[chosenCol][0];
    _columns[chosenCol][0] = top.copyWith(
      kind: TileKind.burning,
      justSpawned: true,
    );
    _turnsSinceLastBurn = 0;
  }

  /// Classic Bookworm Scramble:
  /// Replaces/shuffles board letters while preserving bonus tiles, AND
  /// ignites 1–2 normal tiles as the scramble penalty.
  int scrambleBoard() {
    if (_isGameOver || !hasBoard) return 0;

    _selected.clear();
    _scramblesUsed++;

    // Keep bonus tiles and burning tiles' positions/kinds, generate fresh letters everywhere
    for (var col = 0; col < numCols; col++) {
      for (var row = 0; row < rowsInCol(col); row++) {
        final current = _columns[col][row];
        _columns[col][row] = BoardTile(
          id: _nextTileId++,
          letter: LetterBag.randomLetter(_rng),
          kind: current.kind,
          justSpawned: current.kind == TileKind.burning,
        );
      }
    }

    _ensureHealthyVowelBalance();

    // Penalty: ignite 1 tile (or 2 at level 4+) in upper/middle rows (never instant bottom-row death)
    final firesToAdd = _level >= 4 ? 2 : 1;
    var added = 0;
    final candidates = <GridPos>[];
    for (var col = 0; col < numCols; col++) {
      final maxRow = rowsInCol(col) - 3; // Safe from bottom 2 rows
      for (var row = 0; row <= maxRow; row++) {
        if (_columns[col][row].kind == TileKind.normal) {
          candidates.add(GridPos(col, row));
        }
      }
    }
    candidates.shuffle(_rng);
    for (final pos in candidates) {
      if (added >= firesToAdd) break;
      final t = _columns[pos.col][pos.row];
      _columns[pos.col][pos.row] = t.copyWith(
        kind: TileKind.burning,
        justSpawned: true,
      );
      added++;
    }

    notifyListeners();
    _persistState();
    return added;
  }

  void _updateStats(String word, int points) {
    var updated = _stats.copyWith(
      totalWordsSubmitted: _stats.totalWordsSubmitted + 1,
    );
    if (_score > updated.highScore) {
      updated = updated.copyWith(highScore: _score);
    }
    if (_level > updated.highestLevel) {
      updated = updated.copyWith(highestLevel: _level);
    }
    if (points > updated.bestWordScore) {
      updated = updated.copyWith(bestWord: word, bestWordScore: points);
    }
    if (word.length > updated.longestWord.length) {
      updated = updated.copyWith(longestWord: word);
    }
    _stats = updated;
    storage?.saveStats(_stats);
  }

  // --- Serialization ---

  Map<String, dynamic> toSnapshot() => {
        'v': 1,
        'nextTileId': _nextTileId,
        'score': _score,
        'level': _level,
        'wordsMade': _wordsMade,
        'turnsSinceLastBurn': _turnsSinceLastBurn,
        'scramblesUsed': _scramblesUsed,
        'bonusWord': _bonusWord,
        'bonusWordsCompleted': _bonusWordsCompleted,
        'sessionBestWord': _sessionBestWord,
        'sessionBestWordScore': _sessionBestWordScore,
        'sessionLongestWord': _sessionLongestWord,
        'recentWords': _recentWords.map((e) => e.toJson()).toList(),
        'columns': _columns
            .map((col) => col.map((tile) => tile.toJson()).toList())
            .toList(),
      };

  bool _tryRestoreSnapshot(Map<String, dynamic> json) {
    try {
      final rawCols = json['columns'] as List<dynamic>?;
      if (rawCols == null || rawCols.length != numCols) return false;

      final restoredCols = <List<BoardTile>>[];
      for (var c = 0; c < numCols; c++) {
        final colList = (rawCols[c] as List<dynamic>)
            .map((e) => BoardTile.fromJson(e as Map<String, dynamic>))
            .toList();
        if (colList.length != rowsInCol(c)) return false;
        restoredCols.add(colList);
      }

      _columns = restoredCols;
      _selected.clear();
      _nextTileId = json['nextTileId'] as int? ?? 1000;
      _score = json['score'] as int? ?? 0;
      _level = json['level'] as int? ?? 1;
      _wordsMade = json['wordsMade'] as int? ?? 0;
      _turnsSinceLastBurn = json['turnsSinceLastBurn'] as int? ?? 0;
      _scramblesUsed = json['scramblesUsed'] as int? ?? 0;
      _bonusWord = json['bonusWord'] as String? ?? 'BOOKS';
      _bonusWordsCompleted = json['bonusWordsCompleted'] as int? ?? 0;
      _sessionBestWord = json['sessionBestWord'] as String? ?? '';
      _sessionBestWordScore = json['sessionBestWordScore'] as int? ?? 0;
      _sessionLongestWord = json['sessionLongestWord'] as String? ?? '';
      _recentWords = (json['recentWords'] as List<dynamic>? ?? [])
          .map((e) => RecentWordEntry.fromJson(e as Map<String, dynamic>))
          .toList();
      _isGameOver = false;
      _gameOverTilePos = null;
      return true;
    } catch (_) {
      return false;
    }
  }

  void _persistState() {
    if (storage != null && !_isGameOver && hasBoard) {
      storage!.saveGame(toSnapshot());
    }
  }
}
