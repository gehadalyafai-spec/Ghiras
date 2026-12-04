import 'public_resume.dart';

/// Device-only metadata; never grants permission to stream.
class PublicActivityEntry {
  const PublicActivityEntry({required this.url, required this.title, this.speaker = '',
    this.category = '', this.durationSeconds = 0, this.favorite = false, this.playedAt = 0});
  final String url, title, speaker, category;
  final int durationSeconds, playedAt;
  final bool favorite;
  String get id => Uri.parse(url).pathSegments.last;
  String get origin => Uri.parse(url).origin;

  PublicActivityEntry copyWith({bool? favorite, int? playedAt}) => PublicActivityEntry(
    url: url, title: title, speaker: speaker, category: category, durationSeconds: durationSeconds,
    favorite: favorite ?? this.favorite, playedAt: playedAt ?? this.playedAt);

  Map<String, Object> toJson() => {'url': url, 'title': title, 'speaker': speaker,
    'category': category, 'duration': durationSeconds, 'favorite': favorite, 'playedAt': playedAt};

  static PublicActivityEntry? fromJson(Object? data) {
    if (data is! Map) return null;
    final url = data['url'], title = data['title'];
    if (url is! String || PublicResume.keyFor(url) == null || title is! String ||
        title.trim().isEmpty || title.length > 200) {
      return null;
    }
    String field(String name) {
      final value = data[name];
      return value is String && value.length <= 200 ? value : '';
    }
    final duration = data['duration'], played = data['playedAt'];
    return PublicActivityEntry(url: url, title: title, speaker: field('speaker'),
      category: field('category'), durationSeconds: duration is int && duration >= 0 && duration <= 86400 ? duration : 0,
      favorite: data['favorite'] == true, playedAt: played is int && played > 0 && played <= 8640000000000000 ? played : 0);
  }
}

class PublicActivity {
  static const maxFavorites = 500;
  static const maxHistory = 200;
  final _entries = <String, PublicActivityEntry>{};

  List<PublicActivityEntry> get entries => List.unmodifiable(_entries.values);
  List<PublicActivityEntry> forOrigin(String origin, {required bool favorites}) {
    final items = _entries.values.where((item) => item.origin == origin &&
      (favorites ? item.favorite : item.playedAt > 0)).toList();
    items.sort((a, b) {
      final byTime = b.playedAt.compareTo(a.playedAt);
      return byTime == 0 ? a.title.compareTo(b.title) : byTime;
    });
    return items;
  }

  bool isFavorite(String url) => _entries[url]?.favorite ?? false;

  void restore(Iterable<PublicActivityEntry> items) {
    _entries.clear();
    for (final item in items.take(maxFavorites + maxHistory)) {
      _entries[item.url] = item;
    }
    _trim();
  }

  bool toggle(PublicActivityEntry item) {
    if (PublicResume.keyFor(item.url) == null) return false;
    final previous = _entries[item.url];
    final favorite = !(previous?.favorite ?? false);
    if (favorite && _entries.values.where((row) => row.favorite).length >= maxFavorites) {
      return false;
    }
    _entries[item.url] = item.copyWith(favorite: favorite, playedAt: previous?.playedAt ?? 0);
    _trim();
    return true;
  }

  void played(PublicActivityEntry item, {DateTime? now}) {
    if (PublicResume.keyFor(item.url) == null) return;
    _entries[item.url] = item.copyWith(favorite: isFavorite(item.url),
      playedAt: (now ?? DateTime.now()).millisecondsSinceEpoch);
    _trim();
  }

  void clearHistory(String origin) {
    for (final item in _entries.values.toList()) {
      if (item.origin == origin) _entries[item.url] = item.copyWith(playedAt: 0);
    }
    _trim();
  }

  void _trim() {
    final recent = _entries.values.where((item) => item.playedAt > 0).toList()
      ..sort((a, b) => b.playedAt.compareTo(a.playedAt));
    for (final item in recent.skip(maxHistory)) {
      _entries[item.url] = item.copyWith(playedAt: 0);
    }
    final favorites = _entries.values.where((item) => item.favorite).toList();
    for (final item in favorites.skip(maxFavorites)) {
      _entries[item.url] = item.copyWith(favorite: false);
    }
    _entries.removeWhere((_, item) => !item.favorite && item.playedAt == 0);
  }
}
