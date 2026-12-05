import 'package:flutter/material.dart';
import '../data/home_feed.dart';
import '../data/library_directory.dart';
import '../data/library_store.dart';
import 'ghiras_design.dart';
import 'ghiras_theme.dart';
import 'riwaq.dart';

class GhirasHomePage extends StatelessWidget {
  const GhirasHomePage({super.key, required this.feed, required this.ready,
    required this.favoriteCount, required this.noteCount, required this.listCount,
    required this.resumePosition, required this.onImport, required this.onOpen,
    required this.onCategory, required this.onLibrary, required this.onFavorites,
    required this.onDownloads, required this.onNotes, required this.onLists,
    required this.onExplore, required this.onPublicCatalog, required this.onSeriesDirectory,
    required this.onPlaySeries, required this.catalogConfigured});

  final HomeFeed feed;
  final bool ready, catalogConfigured;
  final int favoriteCount, noteCount, listCount, resumePosition;
  final VoidCallback onImport, onLibrary, onFavorites, onDownloads, onNotes, onLists,
      onExplore, onPublicCatalog, onSeriesDirectory;
  final ValueChanged<LocalEpisode> onOpen;
  final ValueChanged<String> onCategory;
  final ValueChanged<SeriesGroup> onPlaySeries;

  @override
  Widget build(BuildContext context) {
    final resume = feed.resume;
    final discover = feed.discover;
    final hasLibrary = feed.total > 0;
    return ListView(
      key: const PageStorageKey('home-scroll'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('مساحة للروح', style: TextStyle(color: GhirasTheme.muted(context), fontSize: 12)),
            Text('رِواقك اليوم', style: TextStyle(color: GhirasTheme.ink(context), fontSize: 32, fontWeight: FontWeight.w800)),
          ])),
          IconButton.filledTonal(tooltip: 'إضافة صوتية إلى مكتبتي', onPressed: ready ? onImport : null, icon: const Icon(Icons.add)),
        ]),
        const SizedBox(height: 12),
        if (catalogConfigured) ...[
          GhirasHero(actionLabel: 'تصفح المكتبة العامة', onImport: ready ? onPublicCatalog : null),
          const SizedBox(height: 20),
        ],
        if (resume != null)
          _ResumeCard(episode: resume, positionMs: resumePosition, onTap: ready ? () => onOpen(resume) : null)
        else if (!catalogConfigured)
          GhirasHero(actionLabel: hasLibrary ? 'تصفح مكتبتي' : 'أضف صوتية',
            onImport: ready ? (hasLibrary ? onLibrary : onImport) : null),
        const SizedBox(height: 20),
        _QuickActions(actions: [
          (Icons.favorite_border, 'المفضلة', favoriteCount, onFavorites),
          (Icons.download_outlined, 'التنزيلات', feed.downloads, onDownloads),
          (Icons.bookmark_border, 'الفوائد', noteCount, onNotes),
          (Icons.playlist_play, 'قوائمي', listCount, onLists),
        ], enabled: ready),
        if (discover != null && discover.id != resume?.id) ...[
          const SizedBox(height: 22),
          const GhirasSection(title: 'من مكتبتك', subtitle: 'صوتية لم تظهر في سجل استماعك'),
          const SizedBox(height: 10),
          Card(child: ListTile(
            leading: SizedBox(width: 56, height: 56, child: GhirasArtwork(seed: discover.id, category: discover.category)),
            title: Text(discover.title, maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text(discover.speaker.isEmpty ? 'صوتية محفوظة على جهازك' : discover.speaker),
            trailing: const Icon(Icons.play_circle_outline, size: 30),
            onTap: ready ? () => onOpen(discover) : null,
          )),
        ],
        if (feed.latest.isNotEmpty) ...[
          const SizedBox(height: 22),
          GhirasSection(title: 'أضيفت حديثًا', subtitle: 'آخر ما أضفته إلى مكتبتك', action: 'المكتبة', onAction: onLibrary),
          const SizedBox(height: 12),
          _CoverShelf(items: [
            for (final episode in feed.latest) _ShelfItem(
              key: ValueKey(episode.id), seed: episode.id, category: episode.category,
              title: episode.title, subtitle: episode.speaker.isEmpty ? 'صوتية محلية' : episode.speaker,
              onTap: ready ? () => onOpen(episode) : null,
            ),
          ]),
        ],
        if (feed.series.isNotEmpty) ...[
          const SizedBox(height: 22),
          GhirasSection(title: 'سلاسل في مكتبتك', subtitle: 'استمع إلى الدروس بالترتيب', action: 'جميع السلاسل', onAction: onSeriesDirectory),
          const SizedBox(height: 12),
          _CoverShelf(items: [
            for (final group in feed.series) _ShelfItem(
              key: ValueKey((group.name, group.speaker)), seed: '${group.name}:${group.speaker}',
              category: group.episodes.first.category, title: group.name,
              subtitle: '${group.episodes.length} درس · تشغيل السلسلة',
              onTap: ready ? () => onPlaySeries(group) : null,
            ),
          ]),
        ],
        const SizedBox(height: 24),
        GhirasSection(title: 'مجالات غِراس', subtitle: 'أبواب للخير والمعرفة', action: 'استكشف', onAction: onExplore),
        const SizedBox(height: 12),
        GhirasCategories(compact: true, onSelected: onCategory),
        const SizedBox(height: 20),
        if (!catalogConfigured) Card(color: GhirasTheme.accentTile(context), child: ListTile(
          leading: Icon(Icons.cloud_outlined, color: GhirasTheme.ink(context)),
          title: const Text('مكتبة غراس العامة'),
          subtitle: Text(catalogConfigured ? 'تصفّح الصوتيات المنشورة عبر الإنترنت' : 'لم تُربط بالخادم بعد'),
          trailing: const Icon(Icons.chevron_left),
          onTap: ready ? onPublicCatalog : null,
        )),
        if (!hasLibrary) ...[
          const SizedBox(height: 12),
          GhirasEmpty(onImport: ready ? onImport : null),
        ],
        const SizedBox(height: 24),
        Center(child: Text('غِراس  /  رِواق الاستماع', style: TextStyle(color: GhirasTheme.muted(context), fontSize: 12))),
      ],
    );
  }
}

class _ResumeCard extends StatelessWidget {
  const _ResumeCard({required this.episode, required this.positionMs, required this.onTap});
  final LocalEpisode episode;
  final int positionMs;
  final VoidCallback? onTap;

  String get _position {
    final time = Duration(milliseconds: positionMs);
    final minutes = time.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = time.inSeconds.remainder(60).toString().padLeft(2, '0');
    return time.inHours > 0 ? '${time.inHours}:$minutes:$seconds' : '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) => Material(
    color: GhirasTheme.forest, borderRadius: BorderRadius.circular(Riwaq.radius), clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: const EdgeInsets.all(18), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('أكمل استماعك', style: TextStyle(color: GhirasTheme.gold, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          Row(children: [
            SizedBox(width: 70, height: 70, child: GhirasArtwork(seed: episode.id, category: episode.category)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(episode.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              if (episode.speaker.isNotEmpty) Text(episode.speaker, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70)),
              Text(positionMs > 0 ? 'آخر موضع محفوظ: $_position' : 'آخر صوتية استمعت إليها', style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ])),
          ]),
          const SizedBox(height: 12),
          FilledButton.icon(onPressed: onTap, icon: const Icon(Icons.play_arrow),
            style: FilledButton.styleFrom(backgroundColor: GhirasTheme.gold, foregroundColor: GhirasTheme.forest),
            label: const Text('متابعة الاستماع')),
        ],
      )),
    ),
  );
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.actions, required this.enabled});
  final List<(IconData, String, int, VoidCallback)> actions;
  final bool enabled;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, bounds) {
    final cols = bounds.maxWidth >= 330 && MediaQuery.textScalerOf(context).scale(12) <= 16 ? 4 : 2;
    final width = (bounds.maxWidth - 8 * (cols - 1)) / cols;
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (final (icon, title, count, onTap) in actions)
        SizedBox(width: width, child: Material(
          color: GhirasTheme.tile(context), borderRadius: BorderRadius.circular(16),
          child: InkWell(borderRadius: BorderRadius.circular(16), onTap: enabled ? onTap : null,
            child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12), child: Column(children: [
              Icon(icon, color: GhirasTheme.ink(context), size: 24),
              const SizedBox(height: 6),
              Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              Text('$count', style: TextStyle(color: GhirasTheme.muted(context), fontSize: 12)),
            ])),
          ),
        )),
    ]);
  });
}

class _CoverShelf extends StatelessWidget {
  const _CoverShelf({required this.items});
  final List<Widget> items;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 160 + MediaQuery.textScalerOf(context).scale(14) * 4 + MediaQuery.textScalerOf(context).scale(12) * 2,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(width: 12),
      itemBuilder: (_, index) => items[index],
    ),
  );
}

class _ShelfItem extends StatelessWidget {
  const _ShelfItem({super.key, required this.seed, required this.category,
    required this.title, required this.subtitle, required this.onTap});
  final String seed, category, title, subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => SizedBox(width: 148, child: Material(
    color: Colors.transparent,
    child: InkWell(borderRadius: BorderRadius.circular(18), onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Stack(children: [
          SizedBox(width: 148, height: 148, child: GhirasArtwork(seed: seed, category: category)),
          const PositionedDirectional(end: 8, bottom: 8, child: CircleAvatar(
            radius: 18, backgroundColor: GhirasTheme.gold, foregroundColor: GhirasTheme.forest,
            child: Icon(Icons.play_arrow, size: 22),
          )),
        ]),
        const SizedBox(height: 8),
        Text(title, maxLines: 2, overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 14, color: GhirasTheme.ink(context), fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 12, color: GhirasTheme.muted(context))),
      ]),
    ),
  ));
}
