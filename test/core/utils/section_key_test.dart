import 'package:flutter_test/flutter_test.dart';
import 'package:nexo/core/utils/section_key.dart';

void main() {
  group('computeSectionKey', () {
    test('maps empty, digits, and punctuation to #', () {
      expect(computeSectionKey(''), '#');
      expect(computeSectionKey('   '), '#');
      expect(computeSectionKey('123 Song'), '#');
      expect(computeSectionKey('[Intro]'), '#');
    });

    test('normalizes diacritics and lowercases to uppercase ASCII', () {
      expect(computeSectionKey('árbol'), 'A');
      expect(computeSectionKey('Época'), 'E');
      expect(computeSectionKey('Ñoño'), 'N');
      expect(computeSectionKey('zebra'), 'Z');
    });

    test('keeps Cyrillic uppercase letters', () {
      expect(computeSectionKey('яблоко'), 'Я');
    });
  });
}
