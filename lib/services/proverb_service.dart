import 'dart:math';

/// A rich Somali proverb (Maahmaah) engine with categories.
class ProverbService {
  static final _random = Random();

  static const List<Map<String, String>> _proverbs = [
    // ── Waqti / Time ──
    {
      'text': 'Waqti tegay tiigsi ma leh.',
      'meaning': 'Waxaad maanta samayn karto bari haka dhigin.',
      'category': 'waqti',
    },
    {
      'text': 'Rag iyo waqti baa wada ordaya.',
      'meaning': 'Waqtigu waa qaali ee si wanaagsan uga faa\'iidayso.',
      'category': 'waqti',
    },
    {
      'text': 'Waxad tahay qof muhiim ah.',
      'meaning': 'Waqtigaagu waa qaali, naftaadana horumari.',
      'category': 'waqti',
    },

    // ── Dadaal / Effort ──
    {
      'text': 'Qofkii seexdaa siciisu dibi dhalay.',
      'meaning': 'Dadaal la\'aani waxba kama keento.',
      'category': 'dadaal',
    },
    {
      'text': 'Gacmo wadajir bay wax ku gooyaan.',
      'meaning': 'Wada shaqaynta iyo isku duubnidu waa awood.',
      'category': 'dadaal',
    },
    {
      'text': 'Intaadan falin ka fiirso.',
      'meaning': 'Wax walba oo aad qabanayso qorshe u yeel.',
      'category': 'dadaal',
    },
    {
      'text': 'Fari qofkay ku godan tahay baa damqata.',
      'meaning': 'Dhibta qofka haysata isaga ayuun baa dareemi kara.',
      'category': 'dadaal',
    },

    // ── Aqoon / Knowledge ──
    {
      'text': 'Aqoon la\'aani waa iftiin la\'aan.',
      'meaning': 'Aqoontu waa nuurka nolosha.',
      'category': 'aqoon',
    },
    {
      'text': 'Barasho horteed hay nicin.',
      'meaning': 'Intaadan tillaabo qaadin xaqiiqada raadi.',
      'category': 'aqoon',
    },
    {
      'text': 'Aqooni waa awood.',
      'meaning': 'Qofka wax yaqaanaa dadka waa ka horreeyaa.',
      'category': 'aqoon',
    },

    // ── Isku Kalsoonaan / Self-Discipline ──
    {
      'text': 'Ninkii naftiisa yaqaan, cidla laguma helo.',
      'meaning': 'Is-kalsoonidu waa furaha dhiiranaanta.',
      'category': 'isku_kalsoonaan',
    },
    {
      'text': 'Samir iyo iimaan waa furaha nolosha.',
      'meaning': 'Dulqaadka iyo iimaanku waa lagu guuleystaa.',
      'category': 'isku_kalsoonaan',
    },
    {
      'text': 'Hadal badan haan ma buuxiyo.',
      'meaning': 'Ficilka ayaa ka wanaagsan hadalka badan.',
      'category': 'isku_kalsoonaan',
    },

    // ── Guul / Success ──
    {
      'text': 'Abaal raaga rag baa leh.',
      'meaning': 'Guushu waxay u baahan tahay samir iyo karti.',
      'category': 'guul',
    },
    {
      'text': 'Carrab dab yar baa shida, darato wayna wuu demin karaa.',
      'meaning': 'Saameyn wanaagsan abuur si aad u guulaysato.',
      'category': 'guul',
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
