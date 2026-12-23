import 'dart:math';
import 'package:flutter/services.dart' show rootBundle;

class DictionaryService {
  Set<String> _words = {};
  bool _loaded = false;

  bool get isLoaded => _loaded;
  int get wordCount => _words.length;

  /// Curated, recognizable 4-to-7 letter words used as Bonus Word goals
  /// (never obscure Scrabble jargon).
  static const List<String> curatedBonusWords = [
    // 4-letter warmups
    'BOOK', 'WORM', 'READ', 'PAGE', 'TALE', 'GOLD', 'STAR', 'MOON',
    'FIRE', 'WORD', 'GEMS', 'PLAY', 'QUIZ', 'JAZZ', 'GLOW', 'MIND',
    'LUCK', 'FAST', 'WISE', 'TIME', 'WAVE', 'WIND', 'RAIN', 'LEAF',
    'TREE', 'BIRD', 'SONG', 'HOME', 'LOVE', 'HOPE', 'HERO', 'KING',
    'LAMP', 'BELL', 'CAKE', 'GIFT', 'SHIP', 'ROAD', 'PATH', 'PEAK',
    // 5-letter classics
    'STORY', 'NOVEL', 'MAGIC', 'FLAME', 'SPARK', 'CROWN', 'LIGHT',
    'DREAM', 'QUEST', 'SPELL', 'CHARM', 'SHINE', 'BRAVE', 'SWIFT',
    'SMART', 'QUIET', 'PEACE', 'CLOUD', 'STORM', 'OCEAN', 'RIVER',
    'STONE', 'EARTH', 'PLANT', 'BLOOM', 'FRUIT', 'HONEY', 'SWEET',
    'MUSIC', 'DANCE', 'SMILE', 'LAUGH', 'HEART', 'PRIZE', 'BONUS',
    'SCORE', 'POWER', 'SUPER', 'EXTRA', 'LUCKY', 'ROYAL', 'JEWEL',
    'AMBER', 'PEARL', 'CORAL', 'TOPAZ', 'IVORY', 'CEDAR', 'MAPLE',
    'TIGER', 'EAGLE', 'WHALE', 'PANDA', 'OTTER', 'ROBIN', 'RAVEN',
    'GHOST', 'FAIRY', 'GIANT', 'KNIGHT', 'TOWER', 'SWORD', 'SHIELD',
    'COMET', 'ORBIT', 'SOLAR', 'LUNAR', 'FROST', 'BLAZE', 'EMBER',
    'STEAM', 'PRISM', 'GLEAM', 'FLASH', 'BURST', 'DRIFT', 'GLIDE',
    'CHESS', 'PAPER', 'INKED', 'WRITE', 'DRAFT', 'QUOTE', 'VERSE',
    'RHYME', 'PROSE', 'FABLE', 'MYTHS', 'ATLAS', 'INDEX', 'SHELF',
    // 6-letter challenges
    'PUZZLE', 'DRAGON', 'CASTLE', 'WIZARD', 'SCROLL', 'VOLUME',
    'AUTHOR', 'READER', 'LETTER', 'PHRASE', 'RIDDLE', 'WISDOM',
    'WONDER', 'PLANET', 'GALAXY', 'METEOR', 'SILVER', 'GOLDEN',
    'COPPER', 'QUARTZ', 'COBALT', 'VELVET', 'MARBLE', 'GARDEN',
    'FOREST', 'MEADOW', 'ISLAND', 'CANYON', 'VALLEY', 'SUMMIT',
    'WINTER', 'SPRING', 'SUMMER', 'AUTUMN', 'BREEZE', 'SUNSET',
    'BEACON', 'LANTERN', 'CANDLE', 'SPARKS', 'BRIDGE', 'HARBOR',
    'VOYAGE', 'PORTAL', 'TEMPLE', 'MUSEUM', 'TROPHY', 'REWARD',
    'MASTER', 'GENIUS', 'BRIGHT', 'CLEVER', 'STRONG', 'GENTLE',
    'SPIRIT', 'FRIEND', 'FAMILY', 'MEMORY', 'MOMENT', 'FUTURE',
    // 7-letter high-level goals
    'LIBRARY', 'CHAPTER', 'JOURNAL', 'FICTION', 'MYSTERY', 'FANTASY',
    'CLASSIC', 'DIAMOND', 'EMERALD', 'CRYSTAL', 'PHOENIX', 'UNICORN',
    'COMPASS', 'HORIZON', 'JOURNEY', 'VICTORY', 'TRIUMPH', 'HARMONY',
    'RAINBOW', 'THUNDER', 'VOLCANO', 'GLACIER', 'KINGDOM', 'FORTUNE',
  ];

  Future<void> load() async {
    if (_loaded) return;
    final raw = await rootBundle.loadString('assets/dict/words.txt');
    final set = <String>{};
    for (final line in raw.split('\n')) {
      final w = line.trim();
      if (w.length >= 3) {
        set.add(w);
      }
    }
    _words = set;
    _loaded = true;
  }

  /// For unit testing without Flutter asset bundle.
  void loadFromIterable(Iterable<String> words) {
    _words = words.map((w) => w.trim().toUpperCase()).where((w) => w.length >= 3).toSet();
    _loaded = true;
  }

  bool isValidWord(String word) {
    if (word.length < 3) return false;
    return _words.contains(word.toUpperCase());
  }

  /// Picks a fun Bonus Word appropriate for the current level.
  /// Prefers words whose letters overlap well with [boardLetters] so the player
  /// actually has a fair shot at crafting it.
  String pickBonusWord({
    required int level,
    required List<String> boardLetters,
    required Random rng,
    String? exclude,
  }) {
    final minLen = level <= 2 ? 4 : (level <= 5 ? 5 : 6);
    final maxLen = level <= 2 ? 5 : (level <= 5 ? 6 : 7);

    final validPool = curatedBonusWords.where((w) {
      if (w == exclude) return false;
      if (w.length < minLen || w.length > maxLen) return false;
      // Ensure it is also in our loaded dictionary if loaded.
      return !_loaded || _words.contains(w);
    }).toList();

    final pool = validPool.isNotEmpty
        ? validPool
        : curatedBonusWords.where((w) => w != exclude).toList();

    // Count available single characters on board
    final letterCounts = <String, int>{};
    for (final tileStr in boardLetters) {
      for (final ch in tileStr.toUpperCase().split('')) {
        letterCounts[ch] = (letterCounts[ch] ?? 0) + 1;
      }
    }

    // Score each candidate by how many of its letters are currently on the board
    final scored = <MapEntry<String, double>>[];
    for (final word in pool) {
      final needed = <String, int>{};
      for (final ch in word.split('')) {
        needed[ch] = (needed[ch] ?? 0) + 1;
      }
      var matched = 0;
      needed.forEach((ch, count) {
        final avail = letterCounts[ch] ?? 0;
        matched += min(count, avail);
      });
      final ratio = matched / word.length;
      scored.add(MapEntry(word, ratio));
    }

    scored.sort((a, b) => b.value.compareTo(a.value));
    // Pick randomly among the top 15 best-matching words for variety
    final topCount = min(15, scored.length);
    return scored[rng.nextInt(topCount)].key;
  }
}
