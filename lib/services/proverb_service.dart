import 'dart:math';

/// A rich Somali proverb (Maahmaah) engine with categories.
class ProverbService {
  static final _random = Random();

  static const List<Map<String, String>> _proverbs = [
    {
      'text': 'Dadku qorshaha ayay sameyan Alle na goanka ayu leeyahay.',
      'meaning': 'hadii ad dadasho rabi meel cidla kuma dhigayo.',
      'category': 'dadaal',
    },
    {
      'text': 'Diinku waa wad aqli wayo gurigiisa dhabarka ayu ku wataa.',
      'meaning': 'adiguna ka tusalo qado oo qorshe nolshada manta.',
      'category': 'waqti',
    },
    {
      'text': 'Qorshuhu uu fog yahay geeriduna way dhaw dahay.',
      'meaning': 'Mar walba is ku diyari geerida iyo la kulanka Alle.',
      'category': 'waqti',
    },
    {
      'text': 'Dhaguhu waa in anay madax dhaafin.',
      'meaning':
          'xakamaha naftuna haduu dhafo xadkii Alle uu dhigay waxu so dooriyaba waa danbi cadaabeed.',
      'category': 'isku_kalsoonaan',
    },
  ];

  /// Get a random proverb text.
  static String randomProverb() {
    return _proverbs[_random.nextInt(_proverbs.length)]['text']!;
  }

  /// Alias for randomProverb().
  static String random() => randomProverb();

  /// Get a random proverb from a specific category.
  static String randomFromCategory(String category) {
    final filtered = _proverbs.where((p) => p['category'] == category).toList();
    if (filtered.isEmpty) return randomProverb();
    return filtered[_random.nextInt(filtered.length)]['text']!;
  }

  /// Get all proverbs.
  static List<Map<String, String>> allProverbs() =>
      List.unmodifiable(_proverbs);

  /// Get all unique categories.
  static List<String> categories() =>
      _proverbs.map((p) => p['category']!).toSet().toList();
}
