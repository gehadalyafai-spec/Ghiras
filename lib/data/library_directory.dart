import 'arabic_search.dart';
import 'library_store.dart';

class SpeakerGroup {
  const SpeakerGroup(this.name, this.episodes);
  final String name;
  final List<LocalEpisode> episodes;
}

class SeriesGroup {
  const SeriesGroup(this.name, this.speaker, this.episodes);
  final String name, speaker;
  final List<LocalEpisode> episodes;
}

/// Keep identities exact (apart from surrounding whitespace).
/// Search normalization is for discovery, not merging different people.
class LibraryDirectory {
  LibraryDirectory(Iterable<LocalEpisode> episodes) {
    final bySpeaker = <String, List<LocalEpisode>>{};
    final bySeries = <(String, String), List<LocalEpisode>>{};
    for (final episode in episodes) {
      final speaker = episode.speaker.trim();
      final series = episode.series.trim();
      if (speaker.isNotEmpty) {
        (bySpeaker[speaker] ??= []).add(episode);
      }
      if (series.isNotEmpty) {
        (bySeries[(series, speaker)] ??= []).add(episode);
      }
    }
    speakers = List.unmodifiable(bySpeaker.entries.map((entry) =>
      SpeakerGroup(entry.key, List.unmodifiable(entry.value))).toList()
      ..sort((a, b) => _compare(a.name, b.name)));
    series = List.unmodifiable(bySeries.entries.map((entry) =>
      SeriesGroup(entry.key.$1, entry.key.$2, List.unmodifiable(
        List<LocalEpisode>.of(entry.value)..sort(compareSeriesEpisodes)))).toList()
      ..sort((a, b) {
        final name = _compare(a.name, b.name);
        return name != 0 ? name : _compare(a.speaker, b.speaker);
      }));
  }

  late final List<SpeakerGroup> speakers;
  late final List<SeriesGroup> series;

  static int _compare(String a, String b) {
    final result = normalizeArabicSearch(a).compareTo(normalizeArabicSearch(b));
    return result != 0 ? result : a.compareTo(b);
  }

  static int compareSeriesEpisodes(LocalEpisode a, LocalEpisode b) {
    // Unnumbered lessons come after numbered lessons.
    final numberA = a.seriesNumber > 0 ? a.seriesNumber : 10000;
    final numberB = b.seriesNumber > 0 ? b.seriesNumber : 10000;
    final result = numberA.compareTo(numberB);
    if (result != 0) return result;
    final title = _compare(a.title, b.title);
    return title != 0 ? title : a.id.compareTo(b.id);
  }

  static bool matches(LocalEpisode episode, String query) {
    final normalized = normalizeArabicSearch(query);
    if (normalized.isEmpty) return true;
    final text = normalizeArabicSearch([
      episode.title, episode.speaker, episode.category, episode.series,
      if (episode.seriesNumber > 0) episode.seriesNumber.toString(),
    ].join(' '));
    return normalized.split(' ').every(text.contains);
  }
}
