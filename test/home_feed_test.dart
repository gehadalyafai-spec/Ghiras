import 'package:flutter_test/flutter_test.dart';
import 'package:ghiras/data/home_feed.dart';
import 'package:ghiras/data/library_store.dart';

void main() {
  test('empty feed has no fabricated episodes', () {
    final feed = HomeFeed([], []);
    expect(feed.resume, isNull);
    expect(feed.discover, isNull);
    expect(feed.latest, isEmpty);
    expect(feed.series, isEmpty);
    expect(feed.total, 0);
  });

  test('resume skips missing IDs and discovery uses only unseen local items', () {
    const a = LocalEpisode('الأول', 'a', 'a', series: 'زاد', seriesNumber: 1);
    const b = LocalEpisode('الثاني', 'b', 'b', downloadKey: 'download', series: 'زاد', seriesNumber: 2);
    const c = LocalEpisode('الثالث', 'c', 'c');
    final feed = HomeFeed([a, b, c], ['missing', 'b', 'a']);
    expect(feed.resume?.id, 'b');
    expect(feed.discover?.id, 'c');
    expect(feed.latest.map((e) => e.id), ['c', 'a']);
    expect(feed.downloads, 1);
    expect(feed.series.single.episodes.map((e) => e.id), ['a', 'b']);
  });
}
