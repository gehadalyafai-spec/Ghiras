import 'package:flutter_test/flutter_test.dart';
import 'package:ghiras/data/arabic_search.dart';

void main() {
  test('Arabic search ignores diacritics, alef variants and tatweel', () {
    expect(normalizeArabicSearch('إِصْلَاحُ القُلُوب'), 'اصلاح القلوب');
    expect(normalizeArabicSearch('  آلآخِرَة   '), 'الاخرة');
    expect(normalizeArabicSearch('هُدَى'), 'هدي');
    expect(normalizeArabicSearch('غِــرَاس'), 'غراس');
  });
}
