import 'dart:math';
import 'package:flutter/services.dart' show rootBundle;
import '../models/language.dart';

class DictionaryService {
  final Map<GameLanguage, Set<String>> _wordsByLang = {};
  final Map<GameLanguage, Set<String>> _prefixesByLang = {};
  final Map<GameLanguage, Future<void>> _inFlightLoads = {};

  bool isLoadedFor(GameLanguage lang) => _wordsByLang.containsKey(lang);

  int wordCountFor(GameLanguage lang) => _wordsByLang[lang]?.length ?? 0;

  /// Curated, recognizable 4-to-7 letter English Bonus Words.
  static const List<String> curatedBonusWordsEn = [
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

  /// Curated, recognizable 4-to-7 letter Russian Bonus Words (Ё folded into Е).
  static const List<String> curatedBonusWordsRu = [
    // 4-letter warmups
    'ИГРА', 'МОРЕ', 'НЕБО', 'ЛУНА', 'СВЕТ', 'СНЕГ', 'ГРОМ', 'ЛИСТ',
    'ГЛАЗ', 'РУКА', 'ДРУГ', 'ДОЛЯ', 'УРОК', 'ЗНАК', 'ЗВОН', 'КЛАД',
    'ПЛОД', 'РОЗА', 'СОВА', 'ЛИСА', 'ВОЛК', 'ТИГР', 'ОРЛА', 'СЛОН',
    'ЗМЕЯ', 'РЫБА', 'ХЛЕБ', 'ТОРГ', 'ПОРТ', 'МОСТ', 'ПАРК', 'ПОЛЕ',
    'ГОРА', 'РЕКА', 'ВОДА', 'ЗИМА', 'ЛЕТО', 'УТРО', 'НОЧЬ', 'ДЕНЬ',
    // 5-letter classics
    'КНИГА', 'СЛОВО', 'БУКВА', 'ОГОНЬ', 'АЛМАЗ', 'МЕЧТА', 'УДАЧА',
    'ВЕТЕР', 'ДОЖДЬ', 'ВЕСНА', 'ОСЕНЬ', 'ГОРОД', 'ОКЕАН', 'БЕРЕГ',
    'ВОЛНА', 'ЗЕМЛЯ', 'ТРАВА', 'ЗЕРНО', 'ЯГОДА', 'ГРУША', 'СЛИВА',
    'ПТИЦА', 'ПЧЕЛА', 'КОШКА', 'МЫШКА', 'БЕЛКА', 'ЗЕБРА', 'ПАНДА',
    'ЗАМОК', 'БАШНЯ', 'КАРТА', 'ПАРУС', 'ЛОДКА', 'ПОЕЗД', 'ЛАМПА',
    'СВЕЧА', 'ИСКРА', 'ПЛАМЯ', 'ТЕПЛО', 'ХОЛОД', 'ТУМАН', 'ГРОЗА',
    'ПЕСНЯ', 'ТАНЕЦ', 'СЦЕНА', 'СЮЖЕТ', 'РОМАН', 'СТИХИ', 'АВТОР',
    'ТАЙНА', 'ЧУДОМ', 'СИЛАЧ', 'ГЕРОЙ', 'ПРИНЦ', 'КОРОБ', 'СУНДУК',
    'КАМЕНЬ', 'ПЕСОК', 'МЕТАЛ', 'СЕРЕБ', 'РУБИН', 'ТОПАЗ', 'ЯНТАР',
    // 6-letter challenges
    'СОЛНЦЕ', 'ЗВЕЗДА', 'РАДУГА', 'ЗОЛОТО', 'ДРАКОН', 'СКАЗКА',
    'МУЗЫКА', 'ПОБЕДА', 'ЦВЕТОК', 'КОСМОС', 'ОСТРОВ', 'КОРОНА',
    'СЕРДЦЕ', 'УЛЫБКА', 'РАДОСТЬ', 'ДРУЖБА', 'ЛЮБОВЬ', 'ДОРОГА',
    'ТРОПКА', 'МОСТИК', 'ГАВАНЬ', 'КОРАБЛЬ', 'КОМПАС', 'ПОРТАЛ',
    'РЫЦАРЬ', 'КОРОЛЬ', 'МАСТЕР', 'ЗАГАДКА', 'ЧТЕНИЕ', 'ПИСЬМО',
    'ТЕТРАДЬ', 'ЖУРНАЛ', 'СЛОВАРЬ', 'ФИГУРА', 'ШАХМАТ', 'ПРИРОДА',
    'ЛЕСНИК', 'ПОЛЯНА', 'ДОЛИНА', 'ВЕРШИНА', 'ВУЛКАН', 'ЛЕДНИК',
    'ОБЛАКО', 'МОЛНИЯ', 'РАССВЕТ', 'ЗАКАТЫ', 'ЯБЛОКО', 'ВИШНЯК',
    // 7-letter high-level goals
    'СЧАСТЬЕ', 'ИЗУМРУД', 'КРИСТАЛ', 'ПЛАНЕТА', 'ГАЛАКТИ', 'ГОРИЗОН',
    'ИСТОРИЯ', 'КАРТИНА', 'ВЕРНОСТЬ', 'МУДРОСТЬ', 'КРАСОТА', 'СВОБОДА',
    'ПРИЗРАК', 'СОЛОВЕЙ', 'МЕДВЕДЬ', 'ДЕЛЬФИН', 'БАБОЧКА', 'ЛАНДЫШИ',
    'ФОНТАНЫ', 'КАПИТАН', 'МОРЯЧОК', 'ФАНТАЗИ', 'МИСТИКА', 'КЛАССИК',
  ];

  static String normalizeWord(String word, GameLanguage lang) {
    final up = word.trim().toUpperCase();
    return lang == GameLanguage.ru ? up.replaceAll('Ё', 'Е') : up;
  }

  Future<void> load(GameLanguage language) {
    if (_wordsByLang.containsKey(language)) return Future.value();
    final existing = _inFlightLoads[language];
    if (existing != null) return existing;

    final future = _loadInternal(language).whenComplete(() {
      _inFlightLoads.remove(language);
    });
    _inFlightLoads[language] = future;
    return future;
  }

  Future<void> _loadInternal(GameLanguage language) async {
    final assetPath = language == GameLanguage.ru
        ? 'assets/dict/words_ru.txt'
        : 'assets/dict/words.txt';
    final raw = await rootBundle.loadString(assetPath);
    final set = <String>{};
    final prefixes = <String>{};
    for (final line in raw.split('\n')) {
      final w = line.trim();
      if (w.length >= 3) {
        set.add(w);
        if (w.length <= 7) {
          for (var i = 1; i < w.length; i++) {
            prefixes.add(w.substring(0, i));
          }
        }
      }
    }
    _wordsByLang[language] = set;
    _prefixesByLang[language] = prefixes;
  }

  /// For unit testing without Flutter asset bundle.
  void loadFromIterable(
    Iterable<String> words, {
    GameLanguage language = GameLanguage.en,
  }) {
    final set = <String>{};
    final prefixes = <String>{};
    for (final raw in words) {
      final w = normalizeWord(raw, language);
      if (w.length >= 3) {
        set.add(w);
        if (w.length <= 7) {
          for (var i = 1; i < w.length; i++) {
            prefixes.add(w.substring(0, i));
          }
        }
      }
    }
    _wordsByLang[language] = set;
    _prefixesByLang[language] = prefixes;
  }

  bool hasPrefix(String prefix, {GameLanguage language = GameLanguage.en}) {
    final normalized = normalizeWord(prefix, language);
    final prefs = _prefixesByLang[language];
    if (prefs == null) return false;
    return prefs.contains(normalized);
  }

  bool isValidWord(String word, {GameLanguage language = GameLanguage.en}) {
    final normalized = normalizeWord(word, language);
    if (normalized.length < 3) return false;
    final dict = _wordsByLang[language];
    if (dict == null) return false;
    return dict.contains(normalized);
  }

  /// Picks a fun Bonus Word appropriate for the current level and language.
  String pickBonusWord({
    required GameLanguage language,
    required int level,
    required List<String> boardLetters,
    required Random rng,
    String? exclude,
  }) {
    final minLen = level <= 2 ? 4 : (level <= 5 ? 5 : 6);
    final maxLen = level <= 2 ? 5 : (level <= 5 ? 6 : 7);

    final sourceList = language == GameLanguage.ru
        ? curatedBonusWordsRu
        : curatedBonusWordsEn;
    final dict = _wordsByLang[language];

    final validPool = sourceList.where((w) {
      if (w == exclude) return false;
      if (w.length < minLen || w.length > maxLen) return false;
      return dict == null || dict.contains(w);
    }).toList();

    final fallback = sourceList.where((w) {
      if (w == exclude) return false;
      return dict == null || dict.contains(w);
    }).toList();

    final pool = validPool.isNotEmpty
        ? validPool
        : (fallback.isNotEmpty ? fallback : sourceList);

    final letterCounts = <String, int>{};
    for (final tileStr in boardLetters) {
      for (final ch in normalizeWord(tileStr, language).split('')) {
        letterCounts[ch] = (letterCounts[ch] ?? 0) + 1;
      }
    }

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
      scored.add(MapEntry(word, matched / word.length));
    }

    scored.sort((a, b) => b.value.compareTo(a.value));
    final topCount = min(15, scored.length);
    return scored[rng.nextInt(topCount)].key;
  }
}
