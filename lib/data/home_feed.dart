import 'library_directory.dart';
import 'library_store.dart';

/// A local, deterministic feed; no remote recommendations or tracking.
class HomeFeed {
  HomeFeed(Iterable<LocalEpisode> episodes, Iterable<String> recentIds) {
    final library = episodes.toList();
    final byId = {for (final episode in library) episode.id: episode};
    final recent = recentIds.toSet();
    final resumable = recent.map((id) => byId[id]).whereType<LocalEpisode>();
    resume = resumable.isEmpty ? null : resumable.first;
    latest = List.unmodifiable(library.reversed.where((episode) => episode.id != resume?.id).take(8));
    final unseen = library.reversed.where((episode) => !recent.contains(episode.id));
    discover = unseen.isEmpty ? null : unseen.first;
    final directory = LibraryDirectory(library);
    series = List.unmodifiable(directory.series.take(6));
    downloads = library.where((episode) => episode.downloadKey.isNotEmpty).length;
    total = library.length;
  }

  late final LocalEpisode? resume, discover;
  late final List<LocalEpisode> latest;
  late final List<SeriesGroup> series;
  late final int downloads, total;
}
