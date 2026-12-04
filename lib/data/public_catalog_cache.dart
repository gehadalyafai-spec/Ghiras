import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'public_catalog.dart';

class CachedCatalog {
  const CachedCatalog(this.items, this.savedAt);
  final List<PublicEpisode> items;
  final DateTime savedAt;
}

/// A bounded metadata cache, never a source of download authorization.
class PublicCatalogCache {
  PublicCatalogCache({Future<Directory> Function()? directory})
    : _directory = directory ?? getApplicationSupportDirectory;
  final Future<Directory> Function() _directory;
  static const maxItems = 300;
  static const maxBytes = 4 * 1024 * 1024;
  static const lifetime = Duration(days: 7);

  Future<File> _file() async {
    final folder = await _directory();
    return File('${folder.path}${Platform.pathSeparator}ghiras-public-catalog-v1.json');
  }

  Future<CachedCatalog?> read(Uri origin, {DateTime? now}) async {
    try {
      final file = await _file();
      if (!await file.exists() || await file.length() > maxBytes) return null;
      final data = jsonDecode(await file.readAsString());
      if (data is! Map<String, dynamic> || data['version'] != 1 ||
          data['origin'] != origin.origin || data['savedAt'] is! String ||
          data['items'] is! List) {
        return null;
      }
      final savedAt = DateTime.tryParse(data['savedAt'] as String);
      final current = now ?? DateTime.now();
      if (savedAt == null || savedAt.isAfter(current) || current.difference(savedAt) > lifetime) return null;
      final rows = data['items'] as List;
      if (rows.length > maxItems) return null;
      final items = <PublicEpisode>[];
      final ids = <String>{};
      for (final row in rows) {
        if (row is! Map<String, dynamic>) return null;
        final episode = PublicEpisode.fromJson(row, origin);
        if (ids.add(episode.id)) items.add(episode);
      }
      return CachedCatalog(List.unmodifiable(items), savedAt);
    } catch (_) {
      return null;
    }
  }

  Future<void> write(Uri origin, Iterable<PublicEpisode> items, DateTime savedAt) async {
    final file = await _file();
    await file.parent.create(recursive: true);
    final bytes = utf8.encode(jsonEncode({
      'version': 1, 'origin': origin.origin, 'savedAt': savedAt.toUtc().toIso8601String(),
      'items': items.take(maxItems).map((item) => item.toCacheJson()).toList(),
    }));
    if (bytes.length > maxBytes) return;
    final temp = File('${file.path}.tmp');
    try {
      await temp.writeAsBytes(bytes, flush: true);
      await temp.rename(file.path);
    } finally {
      if (await temp.exists()) await temp.delete();
    }
  }
}
