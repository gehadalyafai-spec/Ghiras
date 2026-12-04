import 'package:flutter_test/flutter_test.dart';
import 'package:ghiras/data/library_directory.dart';
import 'package:ghiras/data/library_store.dart';

void main() {
  const a = LocalEpisode('الأول', 'a', 'a', speaker: 'أحمد', series: 'زاد القلب', seriesNumber: 1);
  const b = LocalEpisode('الثاني', 'b', 'b', speaker: 'أحمد', series: 'زاد القلب', seriesNumber: 2);
  const c = LocalEpisode('مقدمة', 'c', 'c', speaker: 'أحمد', series: 'زاد القلب');
  const other = LocalEpisode('درس', 'd', 'd', speaker: 'محمد', series: 'زاد القلب', seriesNumber: 1);

  test('groups same series by speaker and orders numbered lessons first', () {
    final directory = LibraryDirectory([b, c, other, a]);
    expect(directory.speakers.length, 2);
    expect(directory.series.length, 2);
    final series = directory.series.firstWhere((item) => item.speaker == 'أحمد');
    expect(series.episodes.map((item) => item.id).toList(), ['a', 'b', 'c']);
  });

  test('search matches normalized words across metadata', () {
    expect(LibraryDirectory.matches(a, 'احمد القلب'), isTrue);
    expect(LibraryDirectory.matches(a, 'زاد 1'), isTrue);
    expect(LibraryDirectory.matches(a, 'محمد القلب'), isFalse);
    expect(LibraryDirectory.matches(a, '  '), isTrue);
  });
}
