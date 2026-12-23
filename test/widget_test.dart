import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bookworm_deluxe/engine/bookworm_engine.dart';
import 'package:bookworm_deluxe/models/language.dart';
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
      expect(BookwormEngine.areAdjacent(const GridPos(0, 0), const GridPos(1, 0)), isTrue);
      expect(BookwormEngine.areAdjacent(const GridPos(0, 0), const GridPos(1, 1)), isTrue);
      expect(BookwormEngine.areAdjacent(const GridPos(0, 0), const GridPos(1, 2)), isFalse);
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

      engine.columns[0][0] = const BoardTile(id: 901, letter: 'C');
      engine.columns[0][1] = const BoardTile(id: 902, letter: 'A');
      engine.columns[0][2] = const BoardTile(id: 903, letter: 'T');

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
      expect(engine.columns[2][6].id, 950);
      expect(engine.columns[2][6].kind, TileKind.burning);
      expect(engine.hasDangerBurningTile, isTrue);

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

  group('Russian (Cyrillic) mode', () {
    test('generates Cyrillic board, validates Russian words & Ё->Е normalization', () {
      final dict = DictionaryService()
        ..loadFromIterable(
          ['КНИГА', 'СЛОВО', 'МЁД', 'МОРЕ'],
          language: GameLanguage.ru,
        );
      final engine = BookwormEngine(
        dictionary: dict,
        initialLanguage: GameLanguage.ru,
        random: Random(12),
      );
      engine.startNewGame(recordPreviousAsPlayed: false);

      final cyrillicRegex = RegExp(r'^[А-Я]$');
      for (final col in engine.columns) {
        for (final tile in col) {
          expect(cyrillicRegex.hasMatch(tile.letter), isTrue,
              reason: 'Expected Cyrillic letter, got ${tile.letter}');
        }
      }

      // Check Russian point values
      expect(LetterBag.pointsFor('О'), 1);
      expect(LetterBag.pointsFor('К'), 2);
      expect(LetterBag.pointsFor('Ф'), 8);
      expect(LetterBag.pointsFor('Ъ'), 10);

      // Ё normalization: 'МЁД' stored as 'МЕД' matches 'МЕД'
      expect(dict.isValidWord('МЕД', language: GameLanguage.ru), isTrue);
      expect(dict.isValidWord('МЁД', language: GameLanguage.ru), isTrue);

      // Submit a 5-letter Russian word 'КНИГА' -> spawns Emerald tile!
      engine.columns[1][0] = const BoardTile(id: 701, letter: 'К');
      engine.columns[1][1] = const BoardTile(id: 702, letter: 'Н');
      engine.columns[1][2] = const BoardTile(id: 703, letter: 'И');
      engine.columns[1][3] = const BoardTile(id: 704, letter: 'Г');
      engine.columns[1][4] = const BoardTile(id: 705, letter: 'А');
      for (var r = 0; r < 5; r++) {
        engine.tapTile(GridPos(1, r));
      }
      expect(engine.currentWord, 'КНИГА');
      expect(engine.isCurrentWordValid, isTrue);

      final res = engine.submitCurrentWord();
      expect(res, isNotNull);
      expect(res!.breakdown.spawnedBonusTile, TileKind.green);
      expect(engine.score, greaterThan(0));
    });
  });

  group('GameScreen iPhone layout smoke tests (EN & RU)', () {
    for (final lang in [GameLanguage.en, GameLanguage.ru]) {
      for (final entry in {
        'iPhone SE': const Size(375, 667),
        'iPhone 15': const Size(390, 844),
      }.entries) {
        testWidgets(
            'renders cleanly in ${lang.shortLabel} on ${entry.key} without overflow',
            (WidgetTester tester) async {
          tester.view.physicalSize =
              Size(entry.value.width * 2, entry.value.height * 2);
          tester.view.devicePixelRatio = 2.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final dict = DictionaryService()
            ..loadFromIterable(
              ['BOOK', 'WORM', 'READ', 'CAT', 'PLAY'],
              language: GameLanguage.en,
            )
            ..loadFromIterable(
              ['КНИГА', 'СЛОВО', 'МОРЕ', 'ИГРА', 'СВЕТ'],
              language: GameLanguage.ru,
            );
          final engine = BookwormEngine(
            dictionary: dict,
            initialLanguage: lang,
            random: Random(99),
          );
          engine.startNewGame(recordPreviousAsPlayed: false);

          await tester.pumpWidget(
            MaterialApp(
              theme: buildAppTheme(),
              home: GameScreen(engine: engine),
            ),
          );
          await tester.pump(const Duration(milliseconds: 300));

          final s = AppStrings(lang);
          expect(find.text(s.scoreLabel), findsOneWidget);
          expect(find.text(s.bonusLabel), findsOneWidget);
          expect(find.text(s.scramble), findsOneWidget);
          expect(find.text(s.submitWord), findsOneWidget);
          expect(find.text(lang.shortLabel), findsOneWidget);
        });
      }
    }
  });
}
