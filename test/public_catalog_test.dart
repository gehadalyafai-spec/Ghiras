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
  test('unsafe IDs and non-HTTPS origins rejected', () {
    expect(() => PublicCatalog(Uri.parse('http://catalog.example')), throwsFormatException);
    expect(() => PublicCatalog(Uri.parse('https://user:pass@catalog.example')), throwsFormatException);
    expect(() => PublicEpisode.fromJson({
      'id': '../secret', 'title': 'درس', 'duration_seconds': 120,
    }, Uri.parse('https://catalog.example')), throwsFormatException);
  });
}
