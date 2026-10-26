class PledgeNormalizer {
  static const String defaultPledge =
      'Waxaan ballan qaadayaa inaanan waqtigayga ku lumin app-kan, oo aan hadda ku laabto dantayda.';

  /// Normalizes user-entered pledge text to be forgiving of:
  /// - Automatic keyboard capitalization ('Waxan...')
  /// - Common Somali vowel/consonant variations ('waxaan' <-> 'waxan', 'ballantii' <-> 'balantii')
  /// - Apostrophe variations ('’', '`')
  /// - Trailing punctuation automatically inserted by keyboards ('.', '!', etc.)
  /// - Multiple spaces between words
  static String normalize(String text) {
    return text
        .trim()
        .toLowerCase()
        .replaceAll('’', "'")
        .replaceAll('`', "'")
        .replaceAll('waxaan', 'waxan')
        .replaceAll('ballan', 'balan')
        .replaceAll('waqtigeyga', 'waqtigayga')
        .replaceAll('ballantii', 'balantii')
        .replaceAll(RegExp(r'[\.\,\!\?]+$'), '')
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  /// Returns true if the user input matches the target pledge after normalization.
  static bool isMatch(String input, [String target = defaultPledge]) {
    final normInput = normalize(input);
    final normTarget = normalize(target);
    return normInput.isNotEmpty && normInput == normTarget;
  }
}
