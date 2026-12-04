import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghiras/data/public_catalog.dart';
import 'package:ghiras/data/public_catalog_cache.dart';

void main() {
  test('cache preserves metadata, isolates origins and expires', () async {
    final folder = await Directory.systemTemp.createTemp('ghiras-cache-');
    addTearDown(() => folder.delete(recursive: true));
    final cache = PublicCatalogCache(directory: () async => folder);
    final origin = Uri.parse('https://catalog.example');
    final time = DateTime.utc(2026, 12, 4);
    final episode = PublicEpisode.fromJson({
      'id': 'lesson-1', 'title': 'ذكريات الأم', 'duration_seconds': 240,
      'category': 'مجالس العلم', 'download_allowed': true,
    }, origin);
    await cache.write(origin, [episode], time);
    final saved = await cache.read(origin, now: time);
    expect(saved?.items.single.title, 'ذكريات الأم');
    expect(saved?.items.single.category, 'مجالس العلم');
    expect(saved?.items.single.audioUri, origin.resolve('/v1/audio/lesson-1'));
    expect(await cache.read(Uri.parse('https://other.example'), now: time), isNull);
    expect(await cache.read(origin, now: time.add(const Duration(days: 8))), isNull);
    await cache.write(origin, [], time);
    expect((await cache.read(origin, now: time))?.items, isEmpty);
  });
}
