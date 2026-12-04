import 'package:flutter/material.dart';
import '../data/public_catalog.dart';
import 'ghiras_design.dart';

/// The address comes from the configured catalog origin, not a supplied image URL.
/// Do not start network image requests while the catalog is offline.
class PublicEpisodeCover extends StatelessWidget {
  const PublicEpisodeCover({super.key, required this.episode, required this.online});
  final PublicEpisode episode;
  final bool online;

  @override
  Widget build(BuildContext context) {
    final fallback = GhirasArtwork(seed: episode.id, category: episode.category);
    final uri = episode.coverUri;
    if (!online || uri == null) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(uri.toString(), fit: BoxFit.cover,
        cacheWidth: 512, cacheHeight: 512,
        frameBuilder: (context, child, frame, synchronous) => frame == null && !synchronous ? fallback : child,
        errorBuilder: (context, error, stack) => fallback),
    );
  }
}
