import 'dart:io';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghiras/data/library_store.dart';
import 'package:ghiras/data/app_preferences.dart';
import 'package:ghiras/data/public_resume.dart';
import 'package:ghiras/data/public_activity.dart';

void main() {
  test('public activity survives library reload without creating a local file entry', () async {
    final root = await Directory.systemTemp.createTemp('ghiras-activity-');
    try {
      final store = DiskLibraryStore(root: root);
      final activity = PublicActivity();
      const entry = PublicActivityEntry(url: 'https://catalog.example/v1/audio/one', title: 'درس');
      activity.toggle(entry);
      activity.played(entry);
      await store.save(LibrarySnapshot(publicActivity: activity.entries));
      final restored = await DiskLibraryStore(root: root).load();
      expect(restored.publicActivity.single.favorite, isTrue);
      expect(restored.publicActivity.single.playedAt, greaterThan(0));
      expect(restored.episodes, isEmpty);
    } finally {
      await root.delete(recursive: true);
    }
  });
  test('public progress survives disk reload without becoming a local episode', () async {
    final root = await Directory.systemTemp.createTemp('ghiras-public-progress-');
    try {
      final store = DiskLibraryStore(root: root);
      final key = PublicResume.keyFor('https://catalog.example/v1/audio/one')!;
      await store.save(LibrarySnapshot(positions: {key: 12000, 'invalid': 500}));
      final restored = await DiskLibraryStore(root: root).load();
      expect(restored.positions, {key: 12000});
      expect(restored.episodes, isEmpty);
      expect(restored.recent, isEmpty);
    } finally {
      await root.delete(recursive: true);
    }
  });
  test('copy, persist, restore and update a private library', () async {
    final root = await Directory.systemTemp.createTemp('ghiras-test-');
    try {
      final original = File('${root.path}${Platform.pathSeparator}source.mp3');
      await original.writeAsBytes([1, 2, 3, 4]);
      final store = DiskLibraryStore(root: root);
      expect((await store.load()).episodes, isEmpty);
      final e = await store.importFile('اختبار', original.path, 'mp3');
      await original.delete();
      expect(await File(e.path).readAsBytes(), [1, 2, 3, 4]);
      await store.save(LibrarySnapshot(episodes: [e], favorites: {e.id}, positions: {e.id: 12345}, recent: [e.id]));
      final index = File('${root.path}${Platform.pathSeparator}ghiras-library${Platform.pathSeparator}library.json');
      final oldCatalog = jsonDecode(await index.readAsString()) as Map<String, dynamic>;
      oldCatalog.remove('notes');
      oldCatalog.remove('listeningLists');
      oldCatalog.remove('preferences');
      await index.writeAsString(jsonEncode(oldCatalog));
      final restored = await DiskLibraryStore(root: root).load();
      expect(restored.episodes.single.title, 'اختبار');
      expect(restored.episodes.single.series, isEmpty);
      expect(restored.episodes.single.seriesNumber, 0);
      expect(restored.favorites, {e.id});
      expect(restored.positions[e.id], 12345);
      expect(restored.recent, [e.id]);
      expect(restored.notes, isEmpty);
      expect(restored.listeningLists, isEmpty);
      expect(restored.preferences.appearance, GhirasAppearance.system);
      expect(restored.preferences.reduceMotion, isFalse);
      await store.save(LibrarySnapshot(episodes: [e], notes: [
        ListeningNote(id: 'note-1', episodeId: e.id, positionMs: 12345, text: 'فائدة'),
      ]));
      final withNotes = await DiskLibraryStore(root: root).load();
      expect(withNotes.notes.single.text, 'فائدة');
      expect(withNotes.notes.single.positionMs, 12345);
      expect(withNotes.notes.single.episodeId, e.id);
      final streamed = await store.importStream('ملف متدفق', Stream<List<int>>.fromIterable([[5, 6], [7, 8]]), 'm4a');
      expect(await File(streamed.path).readAsBytes(), [5, 6, 7, 8]);
      await expectLater(store.importStream('فارغ', const Stream<List<int>>.empty(), 'mp3'), throwsFormatException);
      await store.save(LibrarySnapshot(episodes: [e]));
      expect((await store.load()).favorites, isEmpty);
      final edited = e.withDetails(title: 'عنوان جديد', speaker: 'متحدث', category: 'تزكية النفس', series: 'زاد القلب', seriesNumber: 3);
      final downloaded = edited.asDownload(speaker: 'متحدث', key: 'https://catalog.example/v1/audio/lesson-1');
      await store.save(LibrarySnapshot(episodes: [downloaded], preferences: const AppPreferences(appearance: GhirasAppearance.dark, reduceMotion: true), listeningLists: [
        ListeningList(id: 'list-1', name: 'مجالس الصباح', episodeIds: [e.id, 'missing', e.id]),
      ]));
      final list = (await store.load()).listeningLists.single;
      expect(list.name, 'مجالس الصباح');
      expect(list.episodeIds, [e.id]);
      final loaded = (await store.load()).episodes.single;
      expect(loaded.title, 'عنوان جديد');
      expect(loaded.speaker, 'متحدث');
      expect(loaded.category, 'تزكية النفس');
      expect(loaded.series, 'زاد القلب');
      expect(loaded.seriesNumber, 3);
      expect(loaded.withDetails(title: 'آخر', speaker: '', category: '').seriesNumber, 3);
      expect(loaded.downloadKey, 'https://catalog.example/v1/audio/lesson-1');
      final prefs = (await store.load()).preferences;
      expect(prefs.appearance, GhirasAppearance.dark);
      expect(prefs.reduceMotion, isTrue);
      expect(loaded.withDetails(title: 'آخر', speaker: '', category: '').downloadKey, loaded.downloadKey);
      await store.save(const LibrarySnapshot());
      await store.deleteAudio(e.id);
      expect(await File(e.path).exists(), isFalse);
      expect((await store.load()).episodes, isEmpty);
      await expectLater(store.deleteAudio('../source.mp3'), throwsFormatException);
    } finally {
      await root.delete(recursive: true);
    }
  });
}
