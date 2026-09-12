import 'dart:math';

/// A rich Somali proverb (Maahmaah) engine with categories.
class ProverbService {
  static final _random = Random();

  static const List<Map<String, String>> _proverbs = [
    // ── Waqti / Time ──
    {
      'text': 'Waqtigu waa seef, haddaadan jarin wuu ku jarayaa.',
      'meaning': 'Waqtigu waa aad u qiimo badan.',
      'category': 'waqti',
    },
    {
      'text': 'Waqti tagay tiigsi ma leh.',
      'meaning': 'Waxaad maanta samayn karto ha dhaafin berri.',
      'category': 'waqti',
    },
    {
      'text': 'Berri waa barasho cusub.',
      'meaning': 'Maalin walba fursad cusub ayaa la helaa.',
      'category': 'waqti',
    },

    // ── Dadaal / Effort ──
    {
      'text': 'Qofkii seexdaa sicii dibi dhalay.',
      'meaning': 'Dadaal la\'aani waxba kama keento.',
      'category': 'dadaal',
    },
    {
      'text': 'Hawl yaraan waa hanti yaraan.',
      'meaning': 'Wax la\'aantii shaqo waxba lama helo.',
      'category': 'dadaal',
    },
    {
      'text': 'Nin aan hawl badnayn, habar badan.',
      'meaning': 'Qof aan waxba qaban wax badan ayuu ka cawdaa.',
      'category': 'dadaal',
    },
    {
      'text': 'Fari qof kay ku godantahay ayaa u kulul.',
      'meaning': 'Dadaal la\'aantii waxba lagama guuleysto.',
      'category': 'dadaal',
    },

    // ── Aqoon / Knowledge ──
    {
      'text': 'Aqoon la\'aani waa iftiin la\'aan.',
      'meaning': 'Aqoontu waa nuurka nolosha.',
      'category': 'aqoon',
    },
    {
      'text': 'Aqoon xumo walbaa hoggaaminteeda leedahay.',
      'meaning': 'Aqoontu waa ilaalin.',
      'category': 'aqoon',
    },
    {
      'text': 'Waxbarasho waa iftiinka berri.',
      'meaning': 'Barashadu waa mustaqbalka.',
      'category': 'aqoon',
    },

    // ── Isku Kalsoonaan / Self-Discipline ──
    {
      'text': 'Ninkii naftisa talo u sheegaa, talo dambe uma baahna.',
      'meaning': 'Is-xakamayntu waa awood.',
      'category': 'isku_kalsoonaan',
    },
    {
      'text': 'Sabrigu waa liin, laakiin miraheeda way macaan yihiin.',
      'meaning': 'Dulqaadku waa lagu guuleysto.',
      'category': 'isku_kalsoonaan',
    },
    {
      'text': 'Hadal badan, hawl yar.',
      'meaning': 'Ficil tusaale wanaagsan ayuu ka roon yahay hadal badan.',
      'category': 'isku_kalsoonaan',
    },
    {
      'text': 'Haddaad doonayso wax aad haysato, xakamo waxaad isticmaasho.',
      'meaning': 'Is-xakamayntu waa furaha guusha.',
      'category': 'isku_kalsoonaan',
    },

    // ── Guul / Success ──
    {
      'text': 'Guusha waxay u imaan dadka dadaala.',
      'meaning': 'Dadaalku waa dariiqa guusha.',
      'category': 'guul',
    },
    {
      'text':
          'Qof walba wuxuu ku guuleystaa waxay ku xidhan tahay dadaalkiisa.',
      'meaning': 'Adiga ayaa mas\'uulka mustaqbalkaaga.',
      'category': 'guul',
    },
  ];

  /// Get a random proverb text.
  static String randomProverb() {
    return _proverbs[_random.nextInt(_proverbs.length)]['text']!;
  }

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
