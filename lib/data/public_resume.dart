/// Device-only bookmarks. Public bookmarks use an origin-scoped audio URI,
/// never a remote ID alone. They are not authorization to stream anything.
class PublicResume {
  static const prefix = 'public:';
  static const maxEntries = 500;
  static const maxPosition = 86400000;

  static String? keyFor(String audioUrl) {
    final uri = Uri.tryParse(audioUrl);
    if (uri == null || !uri.hasAuthority || uri.host.isEmpty ||
        uri.userInfo.isNotEmpty || uri.hasQuery || uri.hasFragment ||
        !RegExp(r'^/v1/audio/[a-zA-Z0-9_-]{1,80}$').hasMatch(uri.path)) {
      return null;
    }
    final loopback = uri.scheme == 'http' && uri.host == '127.0.0.1' && uri.port == 8787;
    if (uri.scheme != 'https' && !loopback) return null;
    if (audioUrl.length > 1024) return null;
    return '$prefix$uri';
  }

  static bool validKey(String key) =>
    key.startsWith(prefix) && keyFor(key.substring(prefix.length)) == key;

  static int read(Map<String, int> positions, String url) {
    final key = keyFor(url);
    return key == null ? 0 : (positions[key] ?? 0);
  }

  static void update(Map<String, int> positions, String key, int position) {
    if (!validKey(key)) return;
    positions.remove(key);
    if (position > 0 && position <= maxPosition) positions[key] = position;
    final keys = positions.keys.where(validKey).toList();
    final excess = keys.length - maxEntries;
    if (excess > 0) {
      for (final old in keys.take(excess)) {
        positions.remove(old);
      }
    }
  }
}
