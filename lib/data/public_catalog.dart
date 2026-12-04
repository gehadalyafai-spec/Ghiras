import 'dart:convert';
import 'dart:io';

class PublicEpisode {
  const PublicEpisode({required this.id, required this.title, required this.speaker,
    required this.description, required this.durationSeconds, required this.audioUri,
    required this.downloadAllowed});
  final String id, title, speaker, description;
  final int durationSeconds;
  final Uri audioUri;
  final bool downloadAllowed;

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
      downloadAllowed: row['download_allowed'] == true);
  }
}

class CatalogPage {
  const CatalogPage(this.items, this.nextPage);
  final List<PublicEpisode> items;
  final int? nextPage;
}

class PublicCatalog {
  PublicCatalog(this.origin) {
    if (origin.scheme != 'https' || origin.host.isEmpty || origin.userInfo.isNotEmpty ||
        origin.hasQuery || origin.hasFragment || (origin.path.isNotEmpty && origin.path != '/')) {
      throw const FormatException('A trusted HTTPS origin is required');
    }
  }
  final Uri origin;
  static const configuredUrl = String.fromEnvironment('GHIRAS_CATALOG_URL');

  Future<CatalogPage> fetchPage(int page) async {
    if (page < 1 || page > 500) throw ArgumentError.value(page);
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final uri = origin.resolve('/v1/episodes').replace(queryParameters: {'page': '$page'});
      final request = await client.getUrl(uri).timeout(const Duration(seconds: 10));
      request.followRedirects = false;
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close().timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) throw HttpException('Catalog HTTP '+response.statusCode.toString());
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
