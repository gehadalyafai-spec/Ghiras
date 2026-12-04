import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'arabic_search.dart';
import 'library_store.dart';

class PublicEpisode {
  const PublicEpisode({required this.id, required this.title, required this.speaker,
    required this.description, required this.durationSeconds, required this.audioUri,
    required this.downloadAllowed, this.coverUri, this.category = '', this.series = '', this.seriesNumber = 0});
  final String id, title, speaker, description, category, series;
  final int durationSeconds, seriesNumber;
  final Uri audioUri;
  final Uri? coverUri;
  final bool downloadAllowed;

  Map<String, Object> toCacheJson() => {
    'id': id, 'title': title, 'speaker': speaker, 'description': description,
    'duration_seconds': durationSeconds, 'download_allowed': downloadAllowed,
    'category': category, 'series_title': series, 'series_number': seriesNumber,
    'has_cover': coverUri != null,
  };

  bool matches(String query) {
    final normalized = normalizeArabicSearch(query);
    final text = normalizeArabicSearch([title, speaker, category, series, description].join(' '));
    return normalized.isEmpty || normalized.split(' ').every(text.contains);
  }

  factory PublicEpisode.fromJson(Map<String, dynamic> row, Uri origin) {
    final id = row['id'];
    final title = row['title'];
    final duration = row['duration_seconds'];
    if (id is! String || !RegExp(r'^[a-zA-Z0-9_-]{1,80}$').hasMatch(id) ||
        title is! String || title.trim().isEmpty || duration is! int || duration <= 0) {
      throw const FormatException('Invalid catalog episode');
    }
    return PublicEpisode(id: id, title: title,
      speaker: row['speaker'] is String ? row['speaker'] as String : '',
      description: row['description'] is String ? row['description'] as String : '',
      durationSeconds: duration, audioUri: origin.resolve('/v1/audio/$id'),
      downloadAllowed: row['download_allowed'] == true,
      coverUri: row['has_cover'] == true ? origin.resolve('/v1/cover/$id') : null,
      category: row['category'] is String ? row['category'] as String : '',
      series: row['series_title'] is String ? row['series_title'] as String : '',
      seriesNumber: row['series_number'] is int && (row['series_number'] as int) >= 1 && (row['series_number'] as int) <= 9999 ? row['series_number'] as int : 0);
  }
}

class CatalogPage {
  const CatalogPage(this.items, this.nextPage);
  final List<PublicEpisode> items;
  final int? nextPage;
}

class CatalogFilter {
  const CatalogFilter({this.query = '', this.category, this.speaker, this.series});
  final String query;
  final String? category, speaker, series;
  bool get isEmpty => query.trim().isEmpty && category == null && speaker == null && series == null;
  Map<String, String> get parameters => {
    if (query.trim().isNotEmpty) 'q': query.trim(),
    if (category != null) 'category': category!,
    if (speaker != null) 'speaker': speaker!,
    if (series != null) 'series': series!,
  };
  bool matches(PublicEpisode episode) => episode.matches(query) &&
      (category == null || category == episode.category) &&
      (speaker == null || speaker == episode.speaker) &&
      (series == null || series == episode.series);
}

class CatalogFacets {
  const CatalogFacets({this.categories = const [], this.speakers = const [],
    this.series = const [], this.truncated = false});
  final List<String> categories, speakers, series;
  final bool truncated;
  factory CatalogFacets.fromJson(Map<String, dynamic> data) {
    List<String> values(String key) {
      final raw = data[key];
      if (raw is! List) return [];
      return raw.whereType<String>().where((s) => s.isNotEmpty).take(200).toSet().toList();
    }
    return CatalogFacets(categories: values('categories'), speakers: values('speakers'),
      series: values('series'), truncated: ['categories', 'speakers', 'series']
        .any((key) => data['${key}_truncated'] == true));
  }
}

enum PublicDirectoryKind { categories, speakers, series }

class PublicDirectoryEntry {
  const PublicDirectoryEntry({required this.name, required this.speaker,
    required this.total, required this.seconds});
  final String name, speaker;
  final int total, seconds;
  factory PublicDirectoryEntry.fromJson(Map<String, dynamic> row) {
    final name = row['name'], speaker = row['speaker'], total = row['total'], seconds = row['seconds'];
    if (name is! String || name.isEmpty || speaker is! String ||
        total is! int || total < 1 || seconds is! int || seconds < 1) {
      throw const FormatException('Invalid directory entry');
    }
    return PublicDirectoryEntry(name: name, speaker: speaker, total: total, seconds: seconds);
  }
  CatalogFilter filter(PublicDirectoryKind kind) => switch (kind) {
    PublicDirectoryKind.categories => CatalogFilter(category: name),
    PublicDirectoryKind.speakers => CatalogFilter(speaker: name),
    PublicDirectoryKind.series => CatalogFilter(series: name, speaker: speaker),
  };
}

class PublicDirectoryResult {
  const PublicDirectoryResult(this.items, this.nextPage);
  final List<PublicDirectoryEntry> items;
  final int? nextPage;
}

class PublicCatalog {
  PublicCatalog(this.origin, {bool allowDebugLoopback = false}) {
    final loopback = kDebugMode && allowDebugLoopback && origin.scheme == 'http' &&
        origin.host == '127.0.0.1' && origin.port == 8787;
    if ((!loopback && origin.scheme != 'https') || origin.host.isEmpty || origin.userInfo.isNotEmpty ||
        origin.hasQuery || origin.hasFragment || (origin.path.isNotEmpty && origin.path != '/')) {
      throw const FormatException('A trusted HTTPS origin is required');
    }
  }
  final Uri origin;
  static const configuredUrl = String.fromEnvironment('GHIRAS_CATALOG_URL');
  static const debugLoopback = kDebugMode && bool.fromEnvironment('GHIRAS_LOCAL_CATALOG');
  bool get isLocalDevelopment => origin.scheme == 'http';

  static const maxDownloadBytes = 250 * 1024 * 1024;

  String downloadKey(PublicEpisode episode) => origin.resolve('/v1/audio/${episode.id}').toString();

  static String? extensionForMime(String? mime) => switch (mime?.toLowerCase()) {
    'audio/mpeg' => 'mp3',
    'audio/mp4' || 'audio/x-m4a' => 'm4a',
    'audio/aac' => 'aac',
    'audio/wav' || 'audio/x-wav' => 'wav',
    'audio/flac' || 'audio/x-flac' => 'flac',
    _ => null,
  };

  Future<LocalEpisode> download(PublicEpisode episode, LibraryStore store,
      {required void Function(double?) onProgress}) async {
    if (!episode.downloadAllowed ||
        !RegExp(r'^[a-zA-Z0-9_-]{1,80}$').hasMatch(episode.id) ||
        episode.audioUri != origin.resolve('/v1/audio/${episode.id}')) {
      throw const FormatException('Download not authorized');
    }
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final request = await client.getUrl(origin.resolve('/v1/download/${episode.id}')).timeout(const Duration(seconds: 15));
      request.followRedirects = false;
      request.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
      final response = await request.close().timeout(const Duration(seconds: 30));
      if (response.statusCode != 200) throw HttpException('Download HTTP ${response.statusCode}');
      final extension = extensionForMime(response.headers.contentType?.mimeType);
      if (extension == null) throw const FormatException('Unsupported audio type');
      final length = response.contentLength;
      if (length == 0 || length > maxDownloadBytes) throw const FormatException('Invalid download size');
      var received = 0;
      Stream<List<int>> checkedStream() async* {
        await for (final chunk in response.timeout(const Duration(seconds: 30))) {
          received += chunk.length;
          if (received > maxDownloadBytes || (length >= 0 && received > length)) {
            throw const FormatException('Download exceeds size limit');
          }
          yield chunk;
          onProgress(length > 0 ? received / length : null);
        }
        if (received == 0 || (length >= 0 && received != length)) {
          throw const FormatException('Incomplete download');
        }
      }
      onProgress(length > 0 ? 0.0 : null);
      final saved = await store.importStream(episode.title, checkedStream(), extension);
      return saved.withDetails(title: episode.title, speaker: episode.speaker, category: episode.category,
        series: episode.series, seriesNumber: episode.seriesNumber).asDownload(speaker: episode.speaker, key: downloadKey(episode));
    } finally {
      client.close(force: true);
    }
  }

  Future<Map<String, dynamic>> _discoveryJson(String path, Map<String, String> params) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final request = await client.getUrl(origin.resolve(path).replace(queryParameters: params))
          .timeout(const Duration(seconds: 10));
      request.followRedirects = false;
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close().timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) throw HttpException('Discovery HTTP ${response.statusCode}');
      final bytes = <int>[];
      await for (final chunk in response.timeout(const Duration(seconds: 10))) {
        bytes.addAll(chunk);
        if (bytes.length > 512 * 1024) throw const FormatException('Discovery response too large');
      }
      final data = jsonDecode(utf8.decode(bytes));
      if (data is! Map<String, dynamic> || data['items'] is! List) {
        throw const FormatException('Invalid discovery response');
      }
      return data;
    } finally {
      client.close(force: true);
    }
  }

  Future<PublicEpisode?> fetchEpisode(String id) async {
    if (!RegExp(r'^[a-zA-Z0-9_-]{1,80}$').hasMatch(id)) throw ArgumentError.value(id);
    final data = await _discoveryJson('/v1/episode', {'id': id});
    final items = data['items'] as List;
    if (items.isEmpty) return null;
    final item = PublicEpisode.fromJson(items.single as Map<String, dynamic>, origin);
    if (item.id != id) throw const FormatException('Unexpected episode');
    return item;
  }

  Future<List<PublicEpisode>> fetchFeatured() async {
    final data = await _discoveryJson('/v1/featured', {});
    return (data['items'] as List).take(12).whereType<Map<String, dynamic>>()
      .map((row) => PublicEpisode.fromJson(row, origin)).toList();
  }

  Future<PublicDirectoryResult> fetchDirectory(PublicDirectoryKind kind, int page) async {
    if (page < 1 || page > 500) throw ArgumentError.value(page);
    final data = await _discoveryJson('/v1/directory', {'kind': kind.name, 'page': '$page'});
    final items = (data['items'] as List).take(30).whereType<Map<String, dynamic>>()
      .map(PublicDirectoryEntry.fromJson).toList();
    final next = data['next_page'];
    return PublicDirectoryResult(items, next is int && next == page + 1 && next <= 500 ? next : null);
  }

  Future<CatalogFacets> fetchFacets() async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final request = await client.getUrl(origin.resolve('/v1/facets')).timeout(const Duration(seconds: 10));
      request.followRedirects = false;
      final response = await request.close().timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) throw HttpException('Facets HTTP ${response.statusCode}');
      final bytes = <int>[];
      await for (final chunk in response.timeout(const Duration(seconds: 10))) {
        bytes.addAll(chunk);
        if (bytes.length > 256 * 1024) throw const FormatException('Facets response too large');
      }
      final data = jsonDecode(utf8.decode(bytes));
      if (data is! Map<String, dynamic>) throw const FormatException('Invalid facets');
      return CatalogFacets.fromJson(data);
    } finally {
      client.close(force: true);
    }
  }

  static const maxSeriesQueue = 300;

  Future<List<PublicEpisode>> fetchSeriesQueue(CatalogFilter filter, {void Function(int)? onProgress, bool Function()? cancelled}) async {
    if (filter.series == null || filter.speaker == null || filter.query.trim().isNotEmpty || filter.category != null) {
      throw ArgumentError('Select a specific series and speaker');
    }
    final items = <PublicEpisode>[];
    final ids = <String>{};
    int? page = 1;
    var pages = 0;
    while (page != null) {
      if (++pages > 10) throw StateError('Series exceeds page limit');
      if (cancelled?.call() == true) throw StateError('Series load cancelled');
      final result = await fetchPage(page, filter: filter);
      items.addAll(result.items.where((item) => ids.add(item.id)));
      if (items.length > maxSeriesQueue || (items.length == maxSeriesQueue && result.nextPage != null)) {
        throw StateError('Series exceeds queue limit');
      }
      onProgress?.call(items.length);
      page = result.nextPage;
    }
    if (cancelled?.call() == true) throw StateError('Series load cancelled');
    return items;
  }

  Future<CatalogPage> fetchPage(int page, {CatalogFilter filter = const CatalogFilter()}) async {
    if (page < 1 || page > 500) throw ArgumentError.value(page);
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final uri = origin.resolve('/v1/episodes').replace(queryParameters: {'page': '$page', ...filter.parameters});
      final request = await client.getUrl(uri).timeout(const Duration(seconds: 10));
      request.followRedirects = false;
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close().timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) throw HttpException('Catalog HTTP ${response.statusCode}');
      final bytes = <int>[];
      await for (final chunk in response.timeout(const Duration(seconds: 10))) {
        bytes.addAll(chunk);
        if (bytes.length > 1024 * 1024) throw const FormatException('Catalog response too large');
      }
      final data = jsonDecode(utf8.decode(bytes));
      if (data is! Map<String, dynamic> || data['items'] is! List) throw const FormatException('Invalid catalog');
      final items = <PublicEpisode>[];
      for (final row in data['items'] as List) {
        if (row is Map<String, dynamic>) items.add(PublicEpisode.fromJson(row, origin));
      }
      final next = data['next_page'];
      return CatalogPage(items, next is int && next == page + 1 && next <= 500 ? next : null);
    } finally {
      client.close(force: true);
    }
  }
}
