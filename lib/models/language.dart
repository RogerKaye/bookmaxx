import 'tile.dart';

enum GameLanguage {
  en,
  ru,
}

extension GameLanguageX on GameLanguage {
  String get code => this == GameLanguage.ru ? 'ru' : 'en';
  String get shortLabel => this == GameLanguage.ru ? 'RU' : 'EN';
  String get nativeName => this == GameLanguage.ru ? 'Русский' : 'English';

  GameLanguage get toggled =>
      this == GameLanguage.en ? GameLanguage.ru : GameLanguage.en;

  static GameLanguage fromCode(String? code) {
    return code == 'ru' ? GameLanguage.ru : GameLanguage.en;
  }
}

class AppStrings {
  final GameLanguage language;

  const AppStrings(this.language);

  bool get isRu => language == GameLanguage.ru;

  String get appName => 'Bookmaxx';

  // HUD
  String get scoreLabel => isRu ? 'СЧЁТ' : 'SCORE';
  String levelBadge(int lvl) => isRu ? 'УР. $lvl' : 'LVL $lvl';
  String bestBadge(String formatted) => isRu ? 'РЕК. $formatted' : 'BEST $formatted';
  String get statsTooltip => isRu ? 'Рекорды и правила' : 'Stats & Rules';
  String get newGameTooltip => isRu ? 'Новая игра' : 'New Game';
  String get switchLangTooltip =>
      isRu ? 'Switch to English' : 'Переключить на русский';
  String get dangerFireBanner => isRu
      ? 'Опасно! Уберите нижний огонь в этот ход!'
      : 'Danger! Clear the bottom fire tile this turn!';

  // Bonus word bar
  String get bonusLabel => isRu ? 'БОНУС' : 'BONUS';
  String get bonusMatchBadge => isRu ? 'ЕСТЬ!' : 'MATCH!';
  String get bonusRewardBadge => isRu ? '3× + ТУШИТ' : '3× + COOL';

  // Word preview bar
  String get bonusChip => isRu ? 'БОНУС 3×' : 'BONUS 3×';
  String get tooShortHint => isRu ? 'От 3 букв' : '3+ letters';
  String get notAWordHint => isRu ? 'Нет слова' : 'Not a word';
  String get idlePrompt => isRu
      ? 'Нажимайте или ведите по соседним буквам'
      : 'Tap or drag adjacent letters to spell a word';

  // Action bar
  String get scramble => isRu ? 'Мешать' : 'Scramble';
  String get hint => isRu ? 'Подск.' : 'Hint';
  String get hintReveal => isRu ? 'Показать' : 'Reveal';
  String get submitWord => isRu ? 'Отправить' : 'Submit Word';
  String submitPoints(int pts) => isRu ? 'Слово  +$pts' : 'Submit  +$pts';
  String get clear => isRu ? 'Сброс' : 'Clear';

  // Hint feedback
  String get feedbackHintStage1 => isRu
      ? 'Подсказка: начните с жёлтой плитки (нажмите ещё раз — всё слово)'
      : 'Hint: start on the glowing tile (tap Hint again for full word)';
  String get feedbackHintStage2 => isRu
      ? 'Подсказка: следуйте по жёлтым цифрам!'
      : 'Hint revealed — follow the numbered gold tiles!';
  String get feedbackNoHintsLeft => isRu
      ? 'Нет подсказок — получите за уровень или Бонус-слово!'
      : 'No hints left — level up or spell Bonus Word to earn +1!';
  String get feedbackNoWordsFound => isRu
      ? 'Слов не найдено — попробуйте «Мешать»!'
      : 'No words found — try Scramble!';
  String get feedbackHintEarned => isRu ? '+1 подсказка!' : '+1 Hint!';

  // Feedback toasts
  String get feedbackBonusWord => isRu ? 'БОНУС-СЛОВО!' : 'BONUS WORD!';
  String feedbackBonusTile(TileKind kind) => isRu
      ? '${tileDisplayName(kind)}!'
      : '${tileDisplayName(kind)} tile!';
  String get feedbackFireCooled => isRu ? 'Огонь потушен!' : 'Fire cooled!';
  String feedbackLevelUp(int lvl) => isRu ? 'Уровень $lvl!' : 'Level $lvl!';
  String feedbackScrambled(int fires) {
    if (isRu) {
      return fires == 1
          ? 'Поле перемешано • +1 огонь'
          : 'Поле перемешано • +$fires огня';
    }
    return 'Board scrambled • $fires fire ${fires == 1 ? 'tile' : 'tiles'} ignited';
  }

  String get feedbackFreshBoard =>
      isRu ? 'Новое поле готово!' : 'Fresh board ready!';
  String feedbackSwitchedLanguage(GameLanguage lang) => lang == GameLanguage.ru
      ? 'Русский режим • кириллица'
      : 'English mode ready';

  // Tile display names
  String tileDisplayName(TileKind kind) {
    if (isRu) {
      switch (kind) {
        case TileKind.green:
          return 'Изумруд';
        case TileKind.gold:
          return 'Золото';
        case TileKind.sapphire:
          return 'Сапфир';
        case TileKind.diamond:
          return 'Алмаз';
        case TileKind.burning:
          return 'Огонь';
        case TileKind.normal:
          return 'Обычная';
      }
    }
    return kind.displayName;
  }

  // Scramble dialog
  String get scrambleDialogTitle =>
      isRu ? 'Перемешать поле?' : 'Scramble Board?';
  String scrambleDialogBody(int fires) {
    if (isRu) {
      final fireText = fires == 1 ? '1 новую огненную плитку' : '$fires новые огненные плитки';
      return 'Заменяет все буквы на поле, сохраняя бонусные плитки, но зажигает $fireText.';
    }
    return 'Replaces all letters on the board while keeping your bonus tiles — '
        'but ignites $fires new burning ${fires == 1 ? 'tile' : 'tiles'}.';
  }

  String get cancel => isRu ? 'Отмена' : 'Cancel';
  String get scrambleConfirm => isRu ? 'Перемешать' : 'Scramble';

  // New game dialog
  String get newGameDialogTitle =>
      isRu ? 'Начать новую игру?' : 'Start New Game?';
  String get newGameDialogBody => isRu
      ? 'Текущее поле будет сброшено. Рекорды и статистика сохранятся.'
      : 'Your current board will be reset. All-time high scores and stats are kept.';
  String get keepPlaying => isRu ? 'Продолжить' : 'Keep Playing';
  String get newGameConfirm => isRu ? 'Новая игра' : 'New Game';

  // Game over dialog
  String get gameOverTitle =>
      isRu ? 'Библиотека сгорела!' : 'Library Burned Down!';
  String get gameOverSubtitle => isRu
      ? 'Огненная плитка дошла до нижнего ряда.'
      : 'A burning tile reached the bottom row.';
  String get newHighScoreBadge =>
      isRu ? 'НОВЫЙ РЕКОРД!' : 'NEW HIGH SCORE!';
  String get finalScore => isRu ? 'Итоговый счёт' : 'Final Score';
  String get levelReached => isRu ? 'Достигнут уровень' : 'Level Reached';
  String get wordsSpelled => isRu ? 'Собрано слов' : 'Words Spelled';
  String get bestWord => isRu ? 'Лучшее слово' : 'Best Word';
  String get longestWord => isRu ? 'Самое длинное' : 'Longest Word';
  String get playAgain => isRu ? 'Играть снова' : 'Play Again';

  // Stats & Rules sheet
  String get statsSheetTitle =>
      isRu ? 'Рекорды и правила' : 'Stats & Tile Guide';
  String get allTimeRecords =>
      isRu ? 'ЛИЧНЫЕ РЕКОРДЫ (РУС)' : 'ALL-TIME RECORDS (EN)';
  String get highScore => isRu ? 'Рекорд' : 'High Score';
  String get highestLevel => isRu ? 'Макс. уровень' : 'Highest Level';
  String levelValue(int lvl) => isRu ? 'Уровень $lvl' : 'Level $lvl';
  String get totalWords => isRu ? 'Всего слов' : 'Total Words';
  String get recentWordsTitle =>
      isRu ? 'ПОСЛЕДНИЕ СЛОВА' : 'RECENT WORDS THIS GAME';
  String get specialTilesTitle =>
      isRu ? 'ОСОБЫЕ ПЛИТКИ И МНОЖИТЕЛИ' : 'SPECIAL TILES & MULTIPLIERS';

  String get emeraldTitle =>
      isRu ? 'Изумрудная плитка (1.5×)' : 'Emerald Tile (1.5×)';
  String get emeraldSubtitle => isRu
      ? 'Появляется за слово из 5 букв. Множители складываются!'
      : 'Spawned by 5-letter words. Stacks with other gems!';

  String get goldTitle => isRu ? 'Золотая плитка (2×)' : 'Gold Tile (2×)';
  String get goldSubtitle => isRu
      ? 'Появляется за слово из 6 букв. Удваивает очки за слово.'
      : 'Spawned by 6-letter words. Doubles your word score.';

  String get sapphireTitle =>
      isRu ? 'Сапфировая плитка (2.5×)' : 'Sapphire Tile (2.5×)';
  String get sapphireSubtitle =>
      isRu ? 'Появляется за слово из 7 букв.' : 'Spawned by 7-letter words.';

  String get diamondTitle =>
      isRu ? 'Алмазная плитка (3×)' : 'Diamond Tile (3×)';
  String get diamondSubtitle => isRu
      ? 'Появляется за слово из 8+ букв. Огромный множитель!'
      : 'Spawned by 8+ letter words. Massive multiplier!';

  String get burningTitle => isRu ? 'Огненная плитка' : 'Burning Tile';
  String get burningSubtitle => isRu
      ? 'Прожигает 1 плитку вниз каждый ход. Используйте её в слове ради бонуса — если дойдёт до низа, игра окончена!'
      : 'Burns down 1 tile each turn. Use it in a word for bonus points — if it burns out the bottom row, game over!';

  String get tipsText => isRu
      ? 'Советы: нажимайте или ведите пальцем по соседним буквам. Нажмите на предыдущую плитку, чтобы вернуться, дважды нажмите на последнюю для быстрой отправки. Буква Ё засчитывается как Е!'
      : 'Tips: Tap or drag across adjacent tiles. Tap an earlier tile to backtrack, double-tap the last tile to submit fast, and spell the Bonus Word for 3× points + cooling 1 fire tile.';

  // Level Up dialog
  String levelUpTitle(int newLevel) =>
      isRu ? 'Уровень $newLevel!' : 'Level $newLevel Reached!';
  String levelUpSubtitle(int completedLevel) => isRu
      ? 'Уровень $completedLevel пройден! Итоги уровня:'
      : 'Level $completedLevel complete! Your highlights:';
  String get levelLongestWordLabel =>
      isRu ? 'Самое длинное слово' : 'Longest Word';
  String get levelHighestWordLabel =>
      isRu ? 'Лучшее слово по очкам' : 'Highest-Scoring Word';
  String get currentScoreLabel => isRu ? 'Текущий счёт' : 'Current Score';
  String get continuePlaying => isRu ? 'Дальше' : 'Continue';
  String letterCountLabel(int count) {
    if (isRu) {
      final mod100 = count % 100;
      final mod10 = count % 10;
      if (mod100 >= 11 && mod100 <= 14) return '$count букв';
      if (mod10 == 1) return '$count буква';
      if (mod10 >= 2 && mod10 <= 4) return '$count буквы';
      return '$count букв';
    }
    return count == 1 ? '1 letter' : '$count letters';
  }

  // Hall of Fame / Leaderboards tabs
  String get tabHallOfFame => isRu ? 'Рекорды' : 'Hall of Fame';
  String get tabTileGuide => isRu ? 'Правила' : 'Tile Guide';
  String get subtabHighScores => isRu ? 'Счёт' : 'High Scores';
  String get subtabLongestWords => isRu ? 'Длинные' : 'Longest';
  String get subtabBestWords => isRu ? 'Очки' : 'Best Words';
  String get currentGameBadge => isRu ? 'ТЕКУЩАЯ' : 'LIVE';
  String get emptyHighScores => isRu
      ? 'Завершите игру, чтобы попасть в таблицу рекордов!'
      : 'Finish a game to record your first high score!';
  String get emptyWordsTable => isRu
      ? 'Собирайте слова на поле — лучшие попадут сюда!'
      : 'Spell words on the board to fill this leaderboard!';
  String wordsCountShort(int count) => isRu ? '$count сл.' : '$count words';
}
