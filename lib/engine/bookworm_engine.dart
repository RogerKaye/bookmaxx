import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/language.dart';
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

enum HintActionResult {
  stage1Shown,
  stage2Revealed,
  alreadyRevealed,
  noHintsLeft,
  noWordsFound,
}

/// Core Bookmaxx (Bookworm Deluxe) game engine with full English & Russian support.
///
/// Grid geometry:
/// - 7 columns (0..6)
/// - Even columns (0, 2, 4, 6) hold 7 tiles (rows 0..6), shifted down by 0.5 tile.
/// - Odd columns (1, 3, 5) hold 8 tiles (rows 0..7).
/// - Total: 52 tiles on screen.
class BookwormEngine extends ChangeNotifier {
  static const int numCols = 7;
  static const int startingHints = 2;
  static const int maxHints = 3;

  static int rowsInCol(int col) => col.isEven ? 7 : 8;

  final DictionaryService dictionary;
  final StorageService? storage;
  final Random _rng;

  GameLanguage _language;
  bool _isSwitchingLanguage = false;

  List<List<BoardTile>> _columns = [];
  final List<GridPos> _selected = [];
  int _nextTileId = 1;

  int _score = 0;
  int _level = 1;
  int _wordsMade = 0;
  int _turnsSinceLastBurn = 0;
  int _scramblesUsed = 0;
  String _bonusWord = 'BOOK';
  int _bonusWordsCompleted = 0;
  bool _isGameOver = false;
  GridPos? _gameOverTilePos;
  List<RecentWordEntry> _recentWords = [];
  PlayerStats _stats = const PlayerStats();

  // Session records
  String _sessionBestWord = '';
  int _sessionBestWordScore = 0;
  String _sessionLongestWord = '';

  // Current-level records (shown on Level Up, then reset for next level)
  String _levelBestWord = '';
  int _levelBestWordScore = 0;
  String _levelLongestWord = '';

  // Visual effect stream for tiles consumed by burning tiles
  int _burnConsumeSeq = 0;
  List<ConsumedTileEvent> _lastConsumedTiles = const [];

  // Two-stage earnable Hint state
  int _hintsRemaining = startingHints;
  List<GridPos> _hintPath = const [];
  int _hintStage = 0; // 0 = none, 1 = start tile, 2 = full path

  BookwormEngine({
    required this.dictionary,
    this.storage,
    GameLanguage initialLanguage = GameLanguage.en,
    Random? random,
  })  : _language = initialLanguage,
        _rng = random ?? Random();

  // --- Public getters ---

  GameLanguage get language => _language;
  AppStrings get strings => AppStrings(_language);
  bool get isSwitchingLanguage => _isSwitchingLanguage;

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
  int get burnConsumeSeq => _burnConsumeSeq;
  List<ConsumedTileEvent> get lastConsumedTiles => _lastConsumedTiles;
  int get hintsRemaining => _hintsRemaining;
  int get hintStage => _hintStage;
  bool get hasActiveHint => _hintStage > 0 && _hintPath.isNotEmpty;
  bool get canRequestHint =>
      !_isGameOver && (_hintStage == 1 || (_hintStage == 0 && _hintsRemaining > 0));

  List<GridPos> get visibleHintPositions {
    if (_hintPath.isEmpty || _hintStage == 0) return const [];
    if (_hintStage == 1) return [_hintPath.first];
    return List.unmodifiable(_hintPath);
  }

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
        return dr == 0 || dr == 1;
      } else {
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
    return dictionary.isValidWord(word, language: _language);
  }

  bool get hasDangerBurningTile {
    if (!hasBoard) return false;
    for (var col = 0; col < numCols; col++) {
      final bottomRow = rowsInCol(col) - 1;
      final t = _columns[col][bottomRow];
      if (t.kind == TileKind.burning && !t.justSpawned) {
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

  static int scoreForLevel(int targetLevel) {
    if (targetLevel <= 1) return 0;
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

  // --- Initialization, Language Switching & Persistence ---

  Future<void> initialize() async {
    if (storage != null) {
      _language = await storage!.loadLanguage();
    }
    await dictionary.load(_language);
    await _loadOrStartForCurrentLanguage();
    // Warm up the alternate language dictionary in the background so EN <-> RU
    // switching is instant and works offline.
    dictionary.load(_language.toggled).catchError((_) {});
  }

  /// Switches between English and Russian, keeping each language's saved board
  /// and personal records completely separate!
  Future<void> setLanguage(GameLanguage newLanguage) async {
    if (newLanguage == _language || _isSwitchingLanguage) return;

    // Save current board before switching away
    _persistState();

    _isSwitchingLanguage = true;
    notifyListeners();

    try {
      await dictionary.load(newLanguage);
      _language = newLanguage;
      await storage?.saveLanguage(newLanguage);
      await _loadOrStartForCurrentLanguage();
    } finally {
      _isSwitchingLanguage = false;
      notifyListeners();
    }
  }

  Future<void> _loadOrStartForCurrentLanguage() async {
    if (storage != null) {
      _stats = await storage!.loadStats(_language);
      final saved = await storage!.loadSavedGame(_language);
      if (saved != null && _tryRestoreSnapshot(saved)) {
        notifyListeners();
        return;
      }
    }
    startNewGame(recordPreviousAsPlayed: false);
  }

  void startNewGame({bool recordPreviousAsPlayed = true}) {
    if (recordPreviousAsPlayed && _wordsMade > 0) {
      _stats = _stats
          .copyWith(gamesPlayed: _stats.gamesPlayed + 1)
          .recordGameScore(
            score: _score,
            level: _level,
            wordsMade: _wordsMade,
          );
      storage?.saveStats(_language, _stats);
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
    _levelBestWord = '';
    _levelBestWordScore = 0;
    _levelLongestWord = '';
    _lastConsumedTiles = const [];
    _hintsRemaining = startingHints;
    _hintPath = const [];
    _hintStage = 0;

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
    final letter = LetterBag.randomLetter(_rng, language: _language);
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
        if (LetterBag.isVowel(tile.letter, _language)) vowelCount++;
      }
    }
    final minVowels = _language == GameLanguage.ru ? 21 : 17;
    var attempts = 0;
    while (vowelCount < minVowels && attempts < 40) {
      attempts++;
      final c = _rng.nextInt(numCols);
      final r = _rng.nextInt(rowsInCol(c));
      final t = _columns[c][r];
      if (!LetterBag.isVowel(t.letter, _language) &&
          t.kind == TileKind.normal) {
        _columns[c][r] = t.copyWith(
          letter: LetterBag.randomLetter(
            _rng,
            language: _language,
            forceVowel: true,
          ),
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
      language: _language,
      level: _level,
      boardLetters: allLetters,
      rng: _rng,
      exclude: _bonusWord,
    );
  }

  // --- Tile Selection (Tap & Drag) ---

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

    _selected
      ..clear()
      ..add(pos);
    notifyListeners();
    return true;
  }

  bool dragEnterTile(GridPos pos) {
    if (_isGameOver || !isValidPos(pos)) return false;

    if (_selected.isEmpty) {
      _selected.add(pos);
      notifyListeners();
      return true;
    }

    if (_selected.last == pos) return false;

    if (_selected.length >= 2 && _selected[_selected.length - 2] == pos) {
      _selected.removeLast();
      notifyListeners();
      return true;
    }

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

  WordSubmissionResult? submitCurrentWord() {
    if (_isGameOver || !isCurrentWordValid) return null;

    final word = currentWord;
    final selectedTiles = _selected.map(tileAt).toList();
    final breakdown = calculateScore(selectedTiles, word);
    final burningCleared =
        selectedTiles.where((t) => t.kind == TileKind.burning).length;

    _score += breakdown.totalPoints;
    _wordsMade++;
    final previousLevel = _level;
    while (_score >= scoreForLevel(_level + 1)) {
      _level++;
    }
    final leveledUp = _level > previousLevel;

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

    if (breakdown.totalPoints > _levelBestWordScore) {
      _levelBestWordScore = breakdown.totalPoints;
      _levelBestWord = word;
    }
    if (word.length > _levelLongestWord.length) {
      _levelLongestWord = word;
    }

    final completedLevelBestWord =
        _levelBestWord.isNotEmpty ? _levelBestWord : _sessionBestWord;
    final completedLevelBestWordScore = _levelBestWord.isNotEmpty
        ? _levelBestWordScore
        : _sessionBestWordScore;
    final completedLevelLongestWord =
        _levelLongestWord.isNotEmpty ? _levelLongestWord : _sessionLongestWord;

    if (leveledUp) {
      _levelBestWord = '';
      _levelBestWordScore = 0;
      _levelLongestWord = '';
    }

    _updateStats(word, breakdown.totalPoints);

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
    _hintPath = const [];
    _hintStage = 0;

    // Earn +1 hint (up to maxHints) on Level Up or Bonus Word!
    var hintEarned = false;
    if ((leveledUp || breakdown.isBonusWord) && _hintsRemaining < maxHints) {
      _hintsRemaining++;
      hintEarned = true;
    }

    if (breakdown.spawnedBonusTile != null && affectedCols.isNotEmpty) {
      final targetCol = affectedCols[_rng.nextInt(affectedCols.length)];
      final topTile = _columns[targetCol][0];
      _columns[targetCol][0] = topTile.copyWith(
        kind: breakdown.spawnedBonusTile!,
        justSpawned: false,
      );
    }

    if (breakdown.isBonusWord) {
      _bonusWordsCompleted++;
      _extinguishLowestBurningTile();
      _pickNextBonusWord();
    }

    final burnedOutPos = _advanceBurningTiles();
    if (burnedOutPos != null) {
      _isGameOver = true;
      _gameOverTilePos = burnedOutPos;
      _stats = _stats
          .copyWith(gamesPlayed: _stats.gamesPlayed + 1)
          .recordGameScore(
            score: _score,
            level: _level,
            wordsMade: _wordsMade,
          );
      storage?.saveStats(_language, _stats);
      storage?.clearSavedGame(_language);
    } else {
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
      previousLevel: previousLevel,
      newLevel: _level,
      levelBestWord: completedLevelBestWord,
      levelBestWordScore: completedLevelBestWordScore,
      levelLongestWord: completedLevelLongestWord,
      triggeredGameOver: _isGameOver,
      matchedBonusWord: breakdown.isBonusWord,
      hintEarned: hintEarned,
    );
  }

  BoardTile _createBalancedTile() {
    var vowels = 0;
    var count = 0;
    for (final col in _columns) {
      for (final t in col) {
        count++;
        if (LetterBag.isVowel(t.letter, _language)) vowels++;
      }
    }
    final vowelRatio = count == 0 ? 0.38 : vowels / count;
    final targetFloor = _language == GameLanguage.ru ? 0.38 : 0.30;
    final forceVowel = vowelRatio < targetFloor && _rng.nextDouble() < 0.65;
    return BoardTile(
      id: _nextTileId++,
      letter: LetterBag.randomLetter(
        _rng,
        language: _language,
        forceVowel: forceVowel,
      ),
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

  GridPos? _advanceBurningTiles() {
    GridPos? gameOverAt;
    final consumed = <ConsumedTileEvent>[];

    for (var col = 0; col < numCols; col++) {
      final height = rowsInCol(col);
      final toDestroy = <int>{};

      for (var row = 0; row < height; row++) {
        final tile = _columns[col][row];
        if (tile.kind != TileKind.burning) continue;

        if (tile.justSpawned) {
          _columns[col][row] = tile.copyWith(justSpawned: false);
          continue;
        }

        if (row == height - 1) {
          gameOverAt ??= GridPos(col, row);
        } else if (_columns[col][row + 1].kind != TileKind.burning) {
          toDestroy.add(row + 1);
        }
      }

      if (toDestroy.isNotEmpty) {
        final kept = <BoardTile>[];
        for (var row = 0; row < height; row++) {
          if (toDestroy.contains(row)) {
            final victim = _columns[col][row];
            consumed.add(
              ConsumedTileEvent(
                eventId: _nextTileId++,
                pos: GridPos(col, row),
                letter: victim.letter,
                points: victim.points,
                kind: victim.kind,
              ),
            );
          } else {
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

    if (consumed.isNotEmpty) {
      _lastConsumedTiles = List.unmodifiable(consumed);
      _burnConsumeSeq++;
    } else {
      _lastConsumedTiles = const [];
    }

    return gameOverAt;
  }

  void _maybeSpawnBurningTile({
    required int wordLength,
    required List<int> affectedCols,
  }) {
    _turnsSinceLastBurn++;

    if (_wordsMade < 4) return;

    final maxFires = min(4, 1 + (_level ~/ 2));
    if (burningTileCount >= maxFires) return;

    var chance = 0.14 + (_level - 1) * 0.045;
    if (wordLength == 3) {
      chance += 0.18;
    } else if (wordLength == 4) {
      chance += 0.04;
    } else if (wordLength >= 5) {
      chance -= 0.10;
    }

    if (_turnsSinceLastBurn >= max(4, 9 - _level)) {
      chance = 0.85;
    }

    chance = chance.clamp(0.05, 0.90);
    if (_rng.nextDouble() > chance) return;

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

  int scrambleBoard() {
    if (_isGameOver || !hasBoard) return 0;

    _selected.clear();
    _hintPath = const [];
    _hintStage = 0;
    _scramblesUsed++;

    for (var col = 0; col < numCols; col++) {
      for (var row = 0; row < rowsInCol(col); row++) {
        final current = _columns[col][row];
        _columns[col][row] = BoardTile(
          id: _nextTileId++,
          letter: LetterBag.randomLetter(_rng, language: _language),
          kind: current.kind,
          justSpawned: current.kind == TileKind.burning,
        );
      }
    }

    _ensureHealthyVowelBalance();

    final firesToAdd = _level >= 4 ? 2 : 1;
    var added = 0;
    final candidates = <GridPos>[];
    for (var col = 0; col < numCols; col++) {
      final maxRow = rowsInCol(col) - 3;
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

  // --- Two-Stage Hint Finder ---

  /// Stage 1: spends 1 hint charge and highlights the starting tile of a smart word.
  /// Stage 2: tapping again on the same turn reveals the full word path for free.
  HintActionResult requestHint() {
    if (_isGameOver || !hasBoard) return HintActionResult.noWordsFound;

    if (_hintStage == 1 && _hintPath.isNotEmpty) {
      _hintStage = 2;
      notifyListeners();
      return HintActionResult.stage2Revealed;
    }
    if (_hintStage >= 2 && _hintPath.isNotEmpty) {
      return HintActionResult.alreadyRevealed;
    }
    if (_hintsRemaining <= 0) {
      return HintActionResult.noHintsLeft;
    }

    final bestPath = _findBestHintPath();
    if (bestPath.isEmpty) {
      return HintActionResult.noWordsFound;
    }

    _hintsRemaining--;
    _hintPath = bestPath;
    _hintStage = 1;
    notifyListeners();
    _persistState();
    return HintActionResult.stage1Shown;
  }

  /// Fast prefix-pruned DFS over the 52-tile staggered hex grid.
  /// Prioritizes words that clear danger/burning tiles, then bonus tiles,
  /// then sweet-spot 4–6 letter words.
  List<GridPos> _findBestHintPath() {
    const maxTiles = 6;
    const maxCandidates = 140;

    final candidates = <_HintCandidate>[];
    final visited = <GridPos>{};
    final path = <GridPos>[];

    // Scan order: start near burning tiles first so fire-clearing words are found quickly
    final startPositions = <GridPos>[];
    for (var col = 0; col < numCols; col++) {
      for (var row = 0; row < rowsInCol(col); row++) {
        startPositions.add(GridPos(col, row));
      }
    }
    startPositions.shuffle(_rng);
    startPositions.sort((a, b) {
      final ta = tileAt(a);
      final tb = tileAt(b);
      final pa = ta.kind == TileKind.burning ? 0 : (ta.kind.isBonus ? 1 : 2);
      final pb = tb.kind == TileKind.burning ? 0 : (tb.kind.isBonus ? 1 : 2);
      return pa.compareTo(pb);
    });

    void dfs(GridPos pos, String current) {
      if (candidates.length >= maxCandidates) return;

      visited.add(pos);
      path.add(pos);

      if (current.length >= 3 &&
          dictionary.isValidWord(current, language: _language)) {
        candidates.add(_scoreHintCandidate(List<GridPos>.from(path), current));
      }

      if (path.length < maxTiles &&
          current.length < 7 &&
          dictionary.hasPrefix(current, language: _language)) {
        for (final next in neighborsOf(pos)) {
          if (visited.contains(next)) continue;
          final nextStr = current + tileAt(next).wordLetters;
          dfs(next, nextStr);
          if (candidates.length >= maxCandidates) break;
        }
      }

      path.removeLast();
      visited.remove(pos);
    }

    for (final start in startPositions) {
      if (candidates.length >= maxCandidates) break;
      final firstLetters = tileAt(start).wordLetters;
      if (!dictionary.hasPrefix(firstLetters, language: _language) &&
          firstLetters.length < 3) {
        continue;
      }
      dfs(start, firstLetters);
    }

    if (candidates.isEmpty) return const [];
    candidates.sort((a, b) => b.priority.compareTo(a.priority));
    return candidates.first.path;
  }

  _HintCandidate _scoreHintCandidate(List<GridPos> path, String word) {
    var priority = _rng.nextInt(15);

    var clearsDangerFire = false;
    var clearsFire = false;
    var usesBonus = false;
    for (final pos in path) {
      final tile = tileAt(pos);
      if (tile.kind == TileKind.burning) {
        clearsFire = true;
        if (pos.row == rowsInCol(pos.col) - 1 && !tile.justSpawned) {
          clearsDangerFire = true;
        }
      } else if (tile.kind.isBonus) {
        usesBonus = true;
      }
    }

    if (clearsDangerFire) priority += 1200;
    if (clearsFire) priority += 450;
    if (usesBonus) priority += 120;
    if (word == _bonusWord) priority += 900;

    // Prefer natural, satisfying 4–6 letter words
    if (word.length == 5) {
      priority += 95;
    } else if (word.length == 4) {
      priority += 85;
    } else if (word.length == 6) {
      priority += 75;
    } else if (word.length >= 7) {
      priority += 65;
    } else {
      priority += 20;
    }

    return _HintCandidate(path: path, priority: priority);
  }

  void _updateStats(String word, int points) {
    var updated = _stats
        .copyWith(
          totalWordsSubmitted: _stats.totalWordsSubmitted + 1,
        )
        .recordWord(word, points);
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
    storage?.saveStats(_language, _stats);
  }

  // --- Serialization ---

  Map<String, dynamic> toSnapshot() => {
        'v': 1,
        'lang': _language.code,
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
        'levelBestWord': _levelBestWord,
        'levelBestWordScore': _levelBestWordScore,
        'levelLongestWord': _levelLongestWord,
        'hintsRemaining': _hintsRemaining,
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
      _bonusWord = json['bonusWord'] as String? ??
          (_language == GameLanguage.ru ? 'КНИГА' : 'BOOK');
      _bonusWordsCompleted = json['bonusWordsCompleted'] as int? ?? 0;
      _sessionBestWord = json['sessionBestWord'] as String? ?? '';
      _sessionBestWordScore = json['sessionBestWordScore'] as int? ?? 0;
      _sessionLongestWord = json['sessionLongestWord'] as String? ?? '';
      _levelBestWord = json['levelBestWord'] as String? ?? '';
      _levelBestWordScore = json['levelBestWordScore'] as int? ?? 0;
      _levelLongestWord = json['levelLongestWord'] as String? ?? '';
      _hintsRemaining = (json['hintsRemaining'] as int? ?? startingHints)
          .clamp(0, maxHints);
      _hintPath = const [];
      _hintStage = 0;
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
      storage!.saveGame(_language, toSnapshot());
    }
  }
}

class _HintCandidate {
  final List<GridPos> path;
  final int priority;

  const _HintCandidate({required this.path, required this.priority});
}
