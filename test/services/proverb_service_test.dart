import 'package:flutter_test/flutter_test.dart';
import 'package:casood/services/proverb_service.dart';

void main() {
  group('ProverbService', () {
    test('randomProverb should return a non-empty string', () {
      final proverb = ProverbService.randomProverb();
      expect(proverb, isNotEmpty);
    });

    test('allProverbs should contain at least 10 proverbs', () {
      final all = ProverbService.allProverbs();
      expect(all.length, greaterThanOrEqualTo(10));
    });

    test('each proverb should have text, meaning, and category', () {
      for (final p in ProverbService.allProverbs()) {
        expect(p.containsKey('text'), true);
        expect(p.containsKey('meaning'), true);
        expect(p.containsKey('category'), true);
        expect(p['text'], isNotEmpty);
        expect(p['meaning'], isNotEmpty);
        expect(p['category'], isNotEmpty);
      }
    });

    test('categories should return all unique categories', () {
      final cats = ProverbService.categories();
      expect(cats, isNotEmpty);
      expect(cats.toSet().length, cats.length); // no duplicates
    });

    test('randomFromCategory returns proverb from that category', () {
      final cats = ProverbService.categories();
      for (final cat in cats) {
        final proverb = ProverbService.randomFromCategory(cat);
        expect(proverb, isNotEmpty);
        // Verify it's actually from that category
        final allInCat = ProverbService.allProverbs()
            .where((p) => p['category'] == cat)
            .map((p) => p['text'])
            .toList();
        expect(allInCat, contains(proverb));
      }
    });

    test('randomFromCategory with unknown category returns any proverb', () {
      final proverb = ProverbService.randomFromCategory('nonexistent');
      expect(proverb, isNotEmpty);
    });
  });
}
