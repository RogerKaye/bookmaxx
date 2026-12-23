import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bookworm_deluxe/engine/bookworm_engine.dart';
import 'package:bookworm_deluxe/models/tile.dart';
import 'package:bookworm_deluxe/screens/game_screen.dart';
import 'package:bookworm_deluxe/services/dictionary_service.dart';
import 'package:bookworm_deluxe/theme/app_theme.dart';

void main() {
  group('BookwormEngine grid & adjacency', () {
    test('board has 7 staggered columns with 52 tiles total', () {
      final dict = DictionaryService()..loadFromIterable(['CAT', 'DOGS', 'BOOKS']);
      final engine = BookwormEngine(dictionary: dict, random: Random(42));
      engine.startNewGame(recordPreviousAsPlayed: false);

      expect(engine.columns.length, 7);
      final heights = engine.columns.map((c) => c.length).toList();
      expect(heights, [7, 8, 7, 8, 7, 8, 7]);
      expect(heights.reduce((a, b) => a + b), 52);
    });

    test('hex adjacency is symmetric across all valid positions', () {
      for (var c = 0; c < BookwormEngine.numCols; c++) {
        for (var r = 0; r < BookwormEngine.rowsInCol(c); r++) {
          final pos = GridPos(c, r);
          final neighbors = BookwormEngine.neighborsOf(pos);
          for (final n in neighbors) {
            expect(BookwormEngine.areAdjacent(pos, n), isTrue);
            expect(BookwormEngine.areAdjacent(n, pos), isTrue);
            expect(BookwormEngine.neighborsOf(n), contains(pos));
          }
        }
      }
      // Specific spot checks for staggered geometry:
      // Even (0, 0) touches odd (1, 0) and (1, 1), NOT (1, 2)
      expect(BookwormEngine.areAdjacent(const GridPos(0, 0), const GridPos(1, 0)), isTrue);
      expect(BookwormEngine.areAdjacent(const GridPos(0, 0), const GridPos(1, 1)), isTrue);
      expect(BookwormEngine.areAdjacent(const GridPos(0, 0), const GridPos(1, 2)), isFalse);
      // Odd (1, 1) touches even (0, 0) and (0, 1), NOT (0, 2)
      expect(BookwormEngine.areAdjacent(const GridPos(1, 1), const GridPos(0, 0)), isTrue);
      expect(BookwormEngine.areAdjacent(const GridPos(1, 1), const GridPos(0, 1)), isTrue);
      expect(BookwormEngine.areAdjacent(const GridPos(1, 1), const GridPos(0, 2)), isFalse);
    });
  });

  group('BookwormEngine scoring, bonuses & burning tiles', () {
    test('calculates letter points, length multipliers, and stacking bonus multipliers', () {
      final dict = DictionaryService()..loadFromIterable(['QUART', 'QUARTS', 'DIAMOND']);
      final engine = BookwormEngine(dictionary: dict, random: Random(7));
      engine.startNewGame(recordPreviousAsPlayed: false);

      final tiles = [
        const BoardTile(id: 1, letter: 'Qu', kind: TileKind.gold), // 10 pts, 2.0x
        const BoardTile(id: 2, letter: 'A', kind: TileKind.normal), // 1 pt
        const BoardTile(id: 3, letter: 'R', kind: TileKind.green), // 1 pt, 1.5x
        const BoardTile(id: 4, letter: 'T', kind: TileKind.normal), // 1 pt
      ];

      // Word 'QUART' has length 5 -> length mult 35, bonus mult 2.0 * 1.5 = 3.0
      final breakdown = engine.calculateScore(tiles, 'QUART');
      expect(breakdown.letterPoints, 13);
      expect(breakdown.lengthMultiplier, 35);
      expect(breakdown.bonusMultiplier, closeTo(3.0, 0.001));
      expect(breakdown.spawnedBonusTile, TileKind.green);
      expect(breakdown.totalPoints, (13 * 35 * 3.0).round());
    });

    test('spawns bonus tiles at 5, 6, 7, and 8+ letters', () {
      expect(BookwormEngine.bonusTileRewardForLength(4), isNull);
      expect(BookwormEngine.bonusTileRewardForLength(5), TileKind.green);
      expect(BookwormEngine.bonusTileRewardForLength(6), TileKind.gold);
      expect(BookwormEngine.bonusTileRewardForLength(7), TileKind.sapphire);
      expect(BookwormEngine.bonusTileRewardForLength(8), TileKind.diamond);
      expect(BookwormEngine.bonusTileRewardForLength(10), TileKind.diamond);
    });

    test('burning tile burns downward and ends game if uncleared at bottom', () {
      final dict = DictionaryService()..loadFromIterable(['CAT', 'DOG', 'SUN']);
      final engine = BookwormEngine(dictionary: dict, random: Random(1));
      engine.startNewGame(recordPreviousAsPlayed: false);

      // Place a valid 3-letter word 'CAT' in column 0 rows 0..2
      engine.columns[0][0] = const BoardTile(id: 901, letter: 'C');
      engine.columns[0][1] = const BoardTile(id: 902, letter: 'A');
      engine.columns[0][2] = const BoardTile(id: 903, letter: 'T');

      // Place an active burning tile in column 2 at second-to-last row (row 5 of 7)
      engine.columns[2][5] = const BoardTile(
        id: 950,
        letter: 'Z',
        kind: TileKind.burning,
        justSpawned: false,
      );

      engine.tapTile(const GridPos(0, 0));
      engine.tapTile(const GridPos(0, 1));
      engine.tapTile(const GridPos(0, 2));
      expect(engine.currentWord, 'CAT');
      expect(engine.isCurrentWordValid, isTrue);

      final res1 = engine.submitCurrentWord();
      expect(res1, isNotNull);
      expect(res1!.triggeredGameOver, isFalse);
      // Burning tile should have burned row 6 and now occupy bottom row (row 6)!
      expect(engine.columns[2][6].id, 950);
      expect(engine.columns[2][6].kind, TileKind.burning);
      expect(engine.hasDangerBurningTile, isTrue);

      // Submit another word without clearing the bottom burning tile -> Game Over!
      engine.columns[0][0] = const BoardTile(id: 911, letter: 'D');
      engine.columns[0][1] = const BoardTile(id: 912, letter: 'O');
      engine.columns[0][2] = const BoardTile(id: 913, letter: 'G');
      engine.tapTile(const GridPos(0, 0));
      engine.tapTile(const GridPos(0, 1));
      engine.tapTile(const GridPos(0, 2));

      final res2 = engine.submitCurrentWord();
      expect(res2, isNotNull);
      expect(res2!.triggeredGameOver, isTrue);
      expect(engine.isGameOver, isTrue);
    });

    test('scramble preserves bonus tiles and adds burning tile penalty', () {
      final dict = DictionaryService()..loadFromIterable(['CAT', 'BOOKS']);
      final engine = BookwormEngine(dictionary: dict, random: Random(3));
      engine.startNewGame(recordPreviousAsPlayed: false);

      engine.columns[3][3] = const BoardTile(
        id: 500,
        letter: 'E',
        kind: TileKind.diamond,
      );

      final firesBefore = engine.burningTileCount;
      final added = engine.scrambleBoard();
      expect(added, greaterThanOrEqualTo(1));
      expect(engine.burningTileCount, firesBefore + added);
      expect(engine.columns[3][3].kind, TileKind.diamond);
    });
  });

  group('GameScreen iPhone layout smoke test', () {
    for (final entry in {
      'iPhone SE': const Size(375, 667),
      'iPhone 15': const Size(390, 844),
    }.entries) {
      testWidgets('renders cleanly on ${entry.key} viewport without overflow',
          (WidgetTester tester) async {
        tester.view.physicalSize =
            Size(entry.value.width * 2, entry.value.height * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final dict = DictionaryService()
          ..loadFromIterable(['BOOK', 'WORM', 'READ', 'CAT', 'PLAY']);
        final engine = BookwormEngine(dictionary: dict, random: Random(99));
        engine.startNewGame(recordPreviousAsPlayed: false);

        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(),
            home: GameScreen(engine: engine),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('SCORE'), findsOneWidget);
        expect(find.text('BONUS'), findsOneWidget);
        expect(find.text('Scramble'), findsOneWidget);
        expect(find.text('Submit Word'), findsOneWidget);
      });
    }
  });
}
