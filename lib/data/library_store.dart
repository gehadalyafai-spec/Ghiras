import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:path_provider/path_provider.dart';
import 'app_preferences.dart';
import 'public_resume.dart';
import 'public_activity.dart';

class LocalEpisode {
  const LocalEpisode(this.title, this.path, this.id, {
    this.speaker = '', this.category = '', this.downloadKey = '',
    this.series = '', this.seriesNumber = 0,
  });
  final String title, path, id, speaker, category, downloadKey, series;
  final int seriesNumber;

  LocalEpisode withDetails({required String title, required String speaker, required String category,
      String? series, int? seriesNumber}) =>
      LocalEpisode(title, path, id, speaker: speaker, category: category, downloadKey: downloadKey,
        series: series ?? this.series, seriesNumber: seriesNumber ?? this.seriesNumber);

  LocalEpisode asDownload({required String speaker, required String key}) =>
      LocalEpisode(title, path, id, speaker: speaker, category: category, downloadKey: key,
        series: series, seriesNumber: seriesNumber);

  Map<String, Object> toJson() => {
    'title': title, 'id': id, 'speaker': speaker, 'category': category, 'downloadKey': downloadKey,
    'series': series, 'seriesNumber': seriesNumber,
  };
}

class ListeningNote {
  const ListeningNote({required this.id, required this.episodeId, required this.positionMs, required this.text});
  final String id, episodeId, text;
  final int positionMs;
  Map<String, Object> toJson() => {
    'id': id, 'episodeId': episodeId, 'positionMs': positionMs, 'text': text,
  };
}

class ListeningList {
  const ListeningList({required this.id, required this.name, this.episodeIds = const []});
  final String id, name;
  final List<String> episodeIds;

  ListeningList copyWith({String? name, List<String>? episodeIds}) =>
      ListeningList(id: id, name: name ?? this.name,
        episodeIds: List.unmodifiable(episodeIds ?? this.episodeIds));

  Map<String, Object> toJson() => {'id': id, 'name': name, 'episodeIds': episodeIds};
}

class LibrarySnapshot {
  const LibrarySnapshot({this.episodes = const [], this.favorites = const {}, this.positions = const {}, this.recent = const [], this.notes = const [], this.listeningLists = const [], this.preferences = const AppPreferences(), this.publicActivity = const []});
  final List<LocalEpisode> episodes;
  final Set<String> favorites;
  final Map<String, int> positions;
  final List<String> recent;
  final List<ListeningNote> notes;
  final List<ListeningList> listeningLists;
  final AppPreferences preferences;
  final List<PublicActivityEntry> publicActivity;
  Map<String, Object> toJson() => {
    'version': 1, 'episodes': episodes.map((e) => e.toJson()).toList(),
    'favorites': favorites.toList(), 'positions': positions, 'recent': recent,
    'notes': notes.map((note) => note.toJson()).toList(),
    'listeningLists': listeningLists.map((list) => list.toJson()).toList(),
    'preferences': preferences.toJson(),
    'publicActivity': publicActivity.map((item) => item.toJson()).toList(),
  };
}

abstract class LibraryStore {
  Future<LibrarySnapshot> load();
  Future<LocalEpisode> importFile(String title, String source, String extension);
  Future<LocalEpisode> importStream(String title, Stream<List<int>> source, String extension);
  Future<void> save(LibrarySnapshot snapshot);
  Future<void> deleteAudio(String id);
}

class DiskLibraryStore implements LibraryStore {
  DiskLibraryStore({Directory? root}) : _providedRoot = root;
  final Directory? _providedRoot;
  Directory? _root;
  Future<void> _queue = Future.value();
  static final _validId = RegExp(r'^[0-9]+-[0-9]+\.(mp3|m4a|wav|aac|flac)$');

  Future<Directory> _directory() async {
    final existing = _root;
    if (existing != null) return existing;
    final base = _providedRoot ?? await getApplicationSupportDirectory();
    final dir = Directory('${base.path}${Platform.pathSeparator}ghiras-library');
    await dir.create(recursive: true);
    _root = dir;
    return dir;
  }

  String _join(Directory dir, String name) => '${dir.path}${Platform.pathSeparator}$name';

  @override
  Future<LibrarySnapshot> load() async {
    final dir = await _directory();
    final index = File(_join(dir, 'library.json'));
    if (!await index.exists()) return const LibrarySnapshot();
    final data = jsonDecode(await index.readAsString()) as Map<String, dynamic>;
    if (data['version'] != 1) throw const FormatException('Unknown library version');
    final episodes = <LocalEpisode>[];
    for (final entry in data['episodes'] as List<dynamic>) {
      final row = entry as Map<String, dynamic>;
      final id = row['id'] as String;
      if (!_validId.hasMatch(id)) continue;
      final path = _join(dir, id);
      if (await File(path).exists()) {
        episodes.add(LocalEpisode(row['title'] as String, path, id,
          speaker: row['speaker'] is String ? row['speaker'] as String : '',
          category: row['category'] is String ? row['category'] as String : '',
          downloadKey: row['downloadKey'] is String ? row['downloadKey'] as String : '',
          series: row['series'] is String ? row['series'] as String : '',
          seriesNumber: row['seriesNumber'] is int && (row['seriesNumber'] as int) > 0 && (row['seriesNumber'] as int) <= 9999 ? row['seriesNumber'] as int : 0,
        ));
      }
    }
    final ids = episodes.map((e) => e.id).toSet();
    final favorites = (data['favorites'] as List<dynamic>).whereType<String>().where(ids.contains).toSet();
    final positions = <String, int>{};
    for (final e in (data['positions'] as Map<String, dynamic>).entries) {
      final value = e.value;
      if (value is! int || value < 0) continue;
      if (ids.contains(e.key)) {
        positions[e.key] = value;
      } else if (PublicResume.validKey(e.key)) {
        PublicResume.update(positions, e.key, value);
      }
    }
    final recent = (data['recent'] as List<dynamic>).whereType<String>().where(ids.contains).toList();
    // Older version-1 catalogs did not contain notes.
    final notes = <ListeningNote>[];
    final rawNotes = data['notes'];
    if (rawNotes is List) {
      for (final row in rawNotes) {
        if (row is! Map) continue;
        final id = row['id'];
        final episodeId = row['episodeId'];
        final position = row['positionMs'];
        final note = row['text'];
        if (id is String && episodeId is String && ids.contains(episodeId) &&
            position is int && position >= 0 && note is String && note.trim().isNotEmpty) {
          notes.add(ListeningNote(id: id, episodeId: episodeId, positionMs: position, text: note));
        }
      }
    }
    final listeningLists = <ListeningList>[];
    final rawLists = data['listeningLists'];
    final listIds = <String>{};
    if (rawLists is List) {
      for (final row in rawLists) {
        if (row is! Map) continue;
        final id = row['id'];
        final name = row['name'];
        final entries = row['episodeIds'];
        if (id is! String || id.isEmpty || name is! String || name.trim().isEmpty ||
            entries is! List || !listIds.add(id)) {
          continue;
        }
        listeningLists.add(ListeningList(id: id, name: name,
          episodeIds: entries.whereType<String>().where(ids.contains).toSet().toList()));
      }
    }
    final activity = PublicActivity();
    final rawActivity = data['publicActivity'];
    if (rawActivity is List) {
      activity.restore(rawActivity.take(700).map(PublicActivityEntry.fromJson).whereType<PublicActivityEntry>());
    }
    return LibrarySnapshot(publicActivity: activity.entries, episodes: episodes, favorites: favorites, positions: positions,
      recent: recent, notes: notes, listeningLists: listeningLists,
      preferences: AppPreferences.fromJson(data['preferences']));
  }

  @override
  Future<LocalEpisode> importFile(String title, String source, String extension) =>
      importStream(title, File(source).openRead(), extension);

  @override
  Future<LocalEpisode> importStream(String title, Stream<List<int>> source, String extension) async {
    final dir = await _directory();
    final id = '${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 30)}.${extension.toLowerCase()}';
    if (!_validId.hasMatch(id)) throw const FormatException('Unsupported audio format');
    final target = File(_join(dir, id));
    final temporary = File('${target.path}.part');
    try {
      final sink = temporary.openWrite();
      try {
        await sink.addStream(source);
        await sink.flush();
      } finally {
        await sink.close();
      }
      if (await temporary.length() == 0) throw const FormatException('Empty audio file');
      await temporary.rename(target.path);
      return LocalEpisode(title, target.path, id);
    } finally {
      if (await temporary.exists()) await temporary.delete();
    }
  }

  @override
  Future<void> deleteAudio(String id) async {
    if (!_validId.hasMatch(id)) throw const FormatException('Invalid audio identifier');
    final dir = await _directory();
    final file = File(_join(dir, id));
    if (await file.exists()) await file.delete();
  }

  @override
  Future<void> save(LibrarySnapshot snapshot) {
    final encoded = jsonEncode(snapshot.toJson());
    final next = _queue.then((_) async {
      final dir = await _directory();
      final target = File(_join(dir, 'library.json'));
      final temp = File(_join(dir, 'library.json.tmp'));
      await temp.writeAsString(encoded, flush: true);
      await temp.rename(target.path);
    });
    // A failed write is reported to its caller but does not poison later writes.
    _queue = next.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return next;
  }
}
