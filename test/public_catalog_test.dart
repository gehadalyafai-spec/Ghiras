import 'package:flutter_test/flutter_test.dart';
import 'package:ghiras/data/public_catalog.dart';

void main() {
  test('episode uses configured origin rather than metadata URL', () {
    final episode = PublicEpisode.fromJson({
      'id': 'lesson-1', 'title': 'درس', 'speaker': 'متحدث',
      'duration_seconds': 120, 'download_allowed': false,
      'audio_path': 'https://unexpected.example/audio',
    }, Uri.parse('https://catalog.example'));
    expect(episode.audioUri.toString(), 'https://catalog.example/v1/audio/lesson-1');
    expect(episode.downloadAllowed, isFalse);
  });
  test('download types and source identity are constrained', () {
    final catalog = PublicCatalog(Uri.parse('https://catalog.example'));
    final episode = PublicEpisode.fromJson({
      'id': 'lesson-1', 'title': 'درس', 'duration_seconds': 120, 'download_allowed': true,
    }, catalog.origin);
    expect(catalog.downloadKey(episode), 'https://catalog.example/v1/audio/lesson-1');
    expect(PublicCatalog.extensionForMime('audio/mpeg'), 'mp3');
    expect(PublicCatalog.extensionForMime('audio/mp4'), 'm4a');
    expect(PublicCatalog.extensionForMime('text/html'), isNull);
  });
  test('local HTTP requires explicit debug-only loopback permission', () {
    expect(() => PublicCatalog(Uri.parse('http://127.0.0.1:8787')), throwsFormatException);
    expect(PublicCatalog(Uri.parse('http://127.0.0.1:8787'), allowDebugLoopback: true).isLocalDevelopment, isTrue);
    expect(() => PublicCatalog(Uri.parse('http://192.168.1.1:8787'), allowDebugLoopback: true), throwsFormatException);
    expect(() => PublicCatalog(Uri.parse('http://127.0.0.1:8080'), allowDebugLoopback: true), throwsFormatException);
  });
  test('public metadata and Arabic search are backward compatible', () {
    final episode = PublicEpisode.fromJson({
      'id': 'lesson-1', 'title': 'الصبر', 'duration_seconds': 240, 'speaker': 'أحمد',
      'category': 'مجالس العلم', 'series_title': 'زاد القلب', 'series_number': 2,
    }, Uri.parse('https://catalog.example'));
    expect(episode.category, 'مجالس العلم');
    expect(episode.series, 'زاد القلب');
    expect(episode.seriesNumber, 2);
    expect(episode.matches('احمد القلب'), isTrue);
    expect(episode.matches('غير موجود'), isFalse);
  });
  test('catalog query parameters and offline filtering', () {
    const filter = CatalogFilter(query: ' احمد ', category: 'مجالس العلم');
    expect(filter.parameters, {'q': 'احمد', 'category': 'مجالس العلم'});
    expect(filter.isEmpty, isFalse);
    final episode = PublicEpisode.fromJson({
      'id': 'one', 'title': 'درس', 'speaker': 'أحمد', 'category': 'مجالس العلم', 'duration_seconds': 120,
    }, Uri.parse('https://catalog.example'));
    expect(filter.matches(episode), isTrue);
    expect(const CatalogFilter().isEmpty, isTrue);
    final facets = CatalogFacets.fromJson({
      'categories': ['مجالس العلم', 'مجالس العلم', 1], 'speakers_truncated': true,
    });
    expect(facets.categories, ['مجالس العلم']);
    expect(facets.truncated, isTrue);
  });
  test('public directory keeps unnamed series separate and rejects malformed entries', () {
    final entry = PublicDirectoryEntry.fromJson({'name': 'زاد', 'speaker': '', 'total': 2, 'seconds': 120});
    expect(entry.filter(PublicDirectoryKind.series).parameters, {'series': 'زاد', 'speaker': ''});
    expect(entry.filter(PublicDirectoryKind.categories).parameters, {'category': 'زاد'});
    expect(() => PublicDirectoryEntry.fromJson({'name': '', 'speaker': '', 'total': 0, 'seconds': 0}), throwsFormatException);
  });
  test('cover metadata uses only catalog origin and survives cache serialization', () {
    final origin = Uri.parse('https://catalog.example');
    final item = PublicEpisode.fromJson({
      'id': 'one', 'title': 'درس', 'duration_seconds': 120, 'has_cover': true,
      'cover_url': 'https://untrusted.example/image',
    }, origin);
    expect(item.coverUri, origin.resolve('/v1/cover/one'));
    expect(PublicEpisode.fromJson(item.toCacheJson(), origin).coverUri, item.coverUri);
    expect(PublicEpisode.fromJson({
      'id': 'two', 'title': 'درس', 'duration_seconds': 120,
    }, origin).coverUri, isNull);
  });
  test('unsafe IDs and non-HTTPS origins rejected', () {
    expect(() => PublicCatalog(Uri.parse('http://catalog.example')), throwsFormatException);
    expect(() => PublicCatalog(Uri.parse('https://user:pass@catalog.example')), throwsFormatException);
    expect(() => PublicEpisode.fromJson({
      'id': '../secret', 'title': 'درس', 'duration_seconds': 120,
    }, Uri.parse('https://catalog.example')), throwsFormatException);
  });
}
