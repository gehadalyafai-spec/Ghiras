import 'dart:async';
import 'package:flutter/material.dart';
import '../data/public_catalog.dart';
import '../data/public_activity.dart';
import 'public_activity_page.dart';
import '../data/public_catalog_cache.dart';
import 'ghiras_design.dart';
import 'riwaq.dart';
import 'public_directory_page.dart';
import 'public_episode_cover.dart';

class PublicPlaybackSelection {
  PublicPlaybackSelection.single(PublicEpisode episode) : episodes = [episode], name = null;
  PublicPlaybackSelection.series(String title, Iterable<PublicEpisode> items)
    : name = title, episodes = List.unmodifiable(items);
  final List<PublicEpisode> episodes;
  final String? name;
}

class PublicCatalogPage extends StatefulWidget {
  const PublicCatalogPage({super.key, required this.catalog, required this.isDownloaded, required this.onDownload, this.positionMs, this.activity, this.onToggleFavorite, this.onClearHistory, this.initialCategory});
  final PublicCatalog catalog;
  final String? initialCategory;
  final int Function(PublicEpisode)? positionMs;
  final PublicActivity? activity;
  final bool Function(PublicActivityEntry)? onToggleFavorite;
  final VoidCallback? onClearHistory;
  final bool Function(PublicEpisode) isDownloaded;
  final Future<void> Function(PublicEpisode, void Function(double?)) onDownload;
  @override
  State<PublicCatalogPage> createState() => _PublicCatalogPageState();
}
class _PublicCatalogPageState extends State<PublicCatalogPage> {
  final _items = <PublicEpisode>[];
  final _cache = PublicCatalogCache();
  bool _cached = false;
  DateTime? _savedAt;
  int? _next = 1;
  bool _loading = false;
  String? _error;
  String? _downloading;
  bool _preparingSeries = false;
  int _seriesCount = 0;
  int _seriesGeneration = 0;
  double? _progress;
  final _queryController = TextEditingController();
  CatalogFilter _applied = const CatalogFilter();
  CatalogFacets _facets = const CatalogFacets();
  bool _facetsAvailable = false;
  List<PublicEpisode> _featured = const [];
  String? _category, _speaker, _series;
  bool _advancedFilters = false;

  List<String> _values(List<String> facets, String Function(PublicEpisode) field, String? selected) =>
      ({...facets, ..._items.map(field).where((value) => value.isNotEmpty),
        if (selected != null) selected}.toList()..sort());

  CatalogFilter get _draft => CatalogFilter(query: _queryController.text,
    category: _category, speaker: _speaker, series: _series);

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  Future<void> _refreshFacets() async {
    try {
      final facets = await widget.catalog.fetchFacets();
      if (mounted) setState(() { _facets = facets; _facetsAvailable = true; });
    } catch (error) {
      debugPrint('[Ghiras/facets] $error');
    }
  }

  Future<void> _refreshDiscovery() async {
    try {
      final featured = await widget.catalog.fetchFeatured();
      if (mounted) setState(() => _featured = featured);
    } catch (error) {
      debugPrint('[Ghiras/featured] $error');
      if (mounted) setState(() => _featured = const []);
    }
  }

  Future<void> _browseDirectory(PublicDirectoryKind kind) async {
    if (_loading || _downloading != null || _cached || _error != null) return;
    final filter = await Navigator.of(context).push<CatalogFilter>(MaterialPageRoute(
      builder: (_) => PublicDirectoryPage(catalog: widget.catalog, kind: kind)));
    if (!mounted || filter == null) return;
    _queryController.clear();
    setState(() {
      _category = filter.category; _speaker = filter.speaker; _series = filter.series;
      _applied = filter;
    });
    await _load(reset: true);
  }

  Future<void> _applySearch() async {
    if (_loading || _downloading != null) return;
    final filter = _draft;
    if (filter.query.trim().split(RegExp(r'\s+')).where((word) => word.isNotEmpty).length > 8) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('استخدم ثماني كلمات أو أقل للبحث.')));
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _applied = filter);
    // Search cached metadata immediately; retry/refresh explicitly reconnects.
    if (_cached && _error != null) return;
    await _load(reset: true);
  }

  Future<void> _download(PublicEpisode item) async {
    if (_downloading != null || _cached || _error != null || _loading) return;
    setState(() { _downloading = item.id; _progress = null; });
    try {
      await widget.onDownload(item, (value) {
        if (mounted) setState(() => _progress = value);
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('حُفظت الصوتية في مكتبتي للاستماع دون إنترنت.')));
    } catch (error) {
      debugPrint('[Ghiras/download] $error');
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر التنزيل. تحقق من الاتصال والإذن والمساحة المتاحة.')));
    } finally {
      if (mounted) setState(() { _downloading = null; _progress = null; });
    }
  }
  @override
  void initState() {
    super.initState();
    _category = widget.initialCategory;
    _applied = _draft;
    unawaited(_initialize());
  }
  Future<void> _initialize() async {
    setState(() => _loading = true);
    final cached = await _cache.read(widget.catalog.origin);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (cached != null) {
        _items.addAll(cached.items);
        _savedAt = cached.savedAt;
        _cached = true;
      }
    });
    await _load(reset: true);
    if (mounted && !_cached && _error == null) {
      unawaited(_refreshFacets());
      unawaited(_refreshDiscovery());
    }
  }

  Future<void> _load({bool reset = false}) async {
    if (_loading || _downloading != null) return;
    final page = reset ? 1 : _next;
    if (page == null) return;
    setState(() { _loading = true; _error = null; });
    try {
      final result = await widget.catalog.fetchPage(page, filter: _applied);
      if (!mounted) return;
      setState(() {
        if (reset) {
          _items.clear();
        }
        final existing = _items.map((e) => e.id).toSet();
        _items.addAll(result.items.where((e) => existing.add(e.id)));
        _next = result.nextPage;
        _cached = false;
        if (page == 1 || _savedAt == null) _savedAt = DateTime.now();
      });
      try {
        if (_applied.isEmpty) {
          await _cache.write(widget.catalog.origin, _items, _savedAt!);
        }
      } catch (error) {
        debugPrint('[Ghiras/cache] $error');
      }
    } catch (error) {
      debugPrint('[Ghiras/catalog] $error');
      final saved = await _cache.read(widget.catalog.origin);
      if (mounted) {
        setState(() {
          if (saved != null) {
            _items
              ..clear()
              ..addAll(saved.items);
            _savedAt = saved.savedAt;
          }
          _cached = _items.isNotEmpty;
          _error = widget.catalog.isLocalDevelopment
            ? 'تعذر الاتصال بالخادم المحلي. تأكد من تشغيله وتوصيل USB ثم أعد المحاولة.'
            : 'تعذر الاتصال بالمكتبة. تحقق من الإنترنت وأعد المحاولة.';
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
  Future<void> _playWholeSeries() async {
    if (_loading || _downloading != null || _preparingSeries) return;
    final name = _applied.series, speaker = _applied.speaker;
    if (name == null || speaker == null) return;
    final generation = ++_seriesGeneration;
    bool active() => mounted && _preparingSeries && generation == _seriesGeneration;
    setState(() { _preparingSeries = true; _seriesCount = 0; });
    try {
      final items = await widget.catalog.fetchSeriesQueue(CatalogFilter(series: name, speaker: speaker),
        cancelled: () => !active(),
        onProgress: (count) { if (active()) setState(() => _seriesCount = count); });
      if (!mounted || !active()) return;
      if (items.isEmpty) throw StateError('Empty series');
      setState(() => _preparingSeries = false);
      Navigator.pop(context, PublicPlaybackSelection.series(name, items));
    } catch (error) {
      debugPrint('[Ghiras/series] $error');
      if (mounted && active()) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر تجهيز السلسلة كاملة، أو تجاوزت 300 درس. يمكنك تشغيل الدروس المعروضة.')));
      }
    } finally {
      if (active()) setState(() => _preparingSeries = false);
    }
  }

  PublicActivityEntry _activityEntry(PublicEpisode item) => PublicActivityEntry(
    url: item.audioUri.toString(), title: item.title, speaker: item.speaker,
    category: item.category, durationSeconds: item.durationSeconds);

  Future<void> _browseActivity(bool favorites) async {
    final activity = widget.activity, toggle = widget.onToggleFavorite, clear = widget.onClearHistory;
    if (_downloading != null || activity == null || toggle == null || clear == null) return;
    final item = await Navigator.of(context).push<PublicEpisode>(MaterialPageRoute(builder: (_) => PublicActivityPage(
      catalog: widget.catalog, activity: activity, favorites: favorites, isDownloaded: widget.isDownloaded,
      onToggleFavorite: toggle, onClearHistory: clear)));
    if (!mounted) return;
    if (item != null) {
      _playSingle(item);
    } else {
      setState(() {});
    }
  }

  void _playSingle(PublicEpisode episode) => Navigator.pop(context, PublicPlaybackSelection.single(episode));

  int _position(PublicEpisode item) => (widget.positionMs?.call(item) ?? 0).clamp(0, item.durationSeconds * 1000).toInt();

  String _resumeLabel(PublicEpisode item) {
    final seconds = _position(item) ~/ 1000;
    return 'استكمال من ${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  String _duration(int seconds) => seconds >= 3600 ? '${seconds ~/ 3600} س ${seconds % 3600 ~/ 60} د' : seconds < 60 ? '$seconds ثانية' : '${seconds ~/ 60} دقيقة';

  Widget _filter(String label, String? value, List<String> values, ValueChanged<String?> onChanged) =>
    DropdownButtonFormField<String>(
      key: ValueKey((label, value)),
      initialValue: value ?? '\u0000all', isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [const DropdownMenuItem(value: '\u0000all', child: Text('الكل')),
        for (final item in values) DropdownMenuItem(value: item, child: Text(item.isEmpty ? 'متحدث غير محدد' : item, overflow: TextOverflow.ellipsis))],
      onChanged: _downloading != null || _loading ? null : (item) => onChanged(item == '\u0000all' ? null : item),
    );

  @override
  Widget build(BuildContext context) {
    if (_preparingSeries) {
      return Scaffold(appBar: AppBar(title: const Text('تجهيز السلسلة')),
        body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(
          mainAxisSize: MainAxisSize.min, children: [
            const CircularProgressIndicator(), const SizedBox(height: 16),
            Text('تم استرجاع $_seriesCount درسًا'),
            TextButton(onPressed: () => setState(() { _seriesGeneration++; _preparingSeries = false; }), child: const Text('إلغاء')),
          ]))));
    }
    final visible = _cached || _error != null || _loading
      ? _items.where(_applied.matches).toList() : _items;
    return PopScope(canPop: _downloading == null, child: Scaffold(
    appBar: AppBar(title: const Text('مكتبة غراس العامة'), actions: [
      IconButton(tooltip: 'تحديث', onPressed: _loading || _downloading != null ? null : () async { await _load(reset: true); if (mounted && !_cached && _error == null) { unawaited(_refreshFacets()); unawaited(_refreshDiscovery()); } }, icon: const Icon(Icons.refresh)),
    ]),
    body: SafeArea(child: CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          sliver: SliverList.list(children: [
        Riwaq.enter(context, Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('فهرس الاستماع', style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(height: 6),
            Text(_applied.category ?? 'مجالس تحيي القلب', style: const TextStyle(fontSize: 28, height: 1.35, fontWeight: FontWeight.w800)),
          ])),
          const SizedBox(width: 64, height: 72, child: RiwaqArch(color: Riwaq.bronze)),
        ])),
        const SizedBox(height: 8),
        Text(widget.catalog.isLocalDevelopment ? 'وضع اختبار محلي عبر USB — لا توجد خدمة سحابية متصلة.' : 'صوتيات منشورة بعد المراجعة. التشغيل يتطلب اتصالًا بالإنترنت.'),
        if (widget.activity != null) ...[
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            ActionChip(avatar: const Icon(Icons.favorite_border), label: const Text('المفضلة العامة'),
              onPressed: _downloading == null ? () => _browseActivity(true) : null),
            ActionChip(avatar: const Icon(Icons.history), label: const Text('سجل الاستماع'),
              onPressed: _downloading == null ? () => _browseActivity(false) : null),
          ]),
        ],
        if (!_cached && _error == null && !_loading && _downloading == null) ...[
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            ActionChip(avatar: const Icon(Icons.category_outlined), label: const Text('المجالات'),
              onPressed: () => _browseDirectory(PublicDirectoryKind.categories)),
            ActionChip(avatar: const Icon(Icons.people_outline), label: const Text('المتحدثون'),
              onPressed: () => _browseDirectory(PublicDirectoryKind.speakers)),
            ActionChip(avatar: const Icon(Icons.menu_book_outlined), label: const Text('السلاسل'),
              onPressed: () => _browseDirectory(PublicDirectoryKind.series)),
          ]),
          if (_applied.isEmpty && _featured.isNotEmpty) ...[
            const SizedBox(height: 18),
            const GhirasSection(title: 'مختارات غراس', subtitle: 'صوتيات اختارتها إدارة المكتبة'),
            const SizedBox(height: 10),
            SizedBox(height: 170 + MediaQuery.textScalerOf(context).scale(14) * 3,
              child: ListView.separated(scrollDirection: Axis.horizontal, itemCount: _featured.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final item = _featured[index];
                  return SizedBox(width: 142, child: InkWell(
                    borderRadius: BorderRadius.circular(16), onTap: () => _playSingle(item),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      SizedBox(width: 142, height: 142, child: PublicEpisodeCover(episode: item, online: true)),
                      const SizedBox(height: 8),
                      Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                    ]),
                  ));
                })),
          ],
        ],
        const SizedBox(height: 12),
        TextField(controller: _queryController, maxLength: 120,
          enabled: !_loading && _downloading == null, textInputAction: TextInputAction.search,
          onSubmitted: (_) => _applySearch(),
          decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'ابحث في المكتبة العامة', counterText: '')),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: FilledButton.icon(onPressed: _loading || _downloading != null ? null : _applySearch,
            icon: const Icon(Icons.search), label: const Text('بحث'))),
          IconButton.outlined(tooltip: 'تصفية متقدمة', onPressed: () => setState(() => _advancedFilters = !_advancedFilters),
            icon: Icon(_advancedFilters ? Icons.expand_less : Icons.tune)),
          TextButton(onPressed: _loading || _downloading != null ? null : () {
            _queryController.clear();
            setState(() { _category = null; _speaker = null; _series = null; });
            unawaited(_applySearch());
          }, child: const Text('مسح')),
        ]),
        if (_advancedFilters) ...[
          const SizedBox(height: 8),
          _filter('المتحدث', _speaker, _values(_facets.speakers, (item) => item.speaker, _speaker), (value) => setState(() => _speaker = value)),
          const SizedBox(height: 8),
          _filter('السلسلة', _series, _values(_facets.series, (item) => item.series, _series), (value) => setState(() => _series = value)),
          if (_facets.truncated || !_facetsAvailable) const Text('يمكنك أيضًا البحث باسم المتحدث أو السلسلة.'),
        ],
        const SizedBox(height: 18),
        const Text('تصفح حسب التصنيف', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          for (final category in <String?>[null, ...{
            ...GhirasCategories.entries.reversed.map((entry) => entry.$1),
            ..._values(_facets.categories, (item) => item.category, _category),
          }])
            Padding(padding: const EdgeInsetsDirectional.only(end: 8), child: ChoiceChip(
              label: Text(category ?? 'الكل'), selected: _applied.category == category,
              showCheckmark: false,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
              onSelected: _loading || _downloading != null ? null : (_) {
                setState(() => _category = category);
                unawaited(_applySearch());
              })),
        ])),
        const SizedBox(height: 6),
        const Divider(),
        const SizedBox(height: 16),
        if (_loading) const LinearProgressIndicator(),
        if (_downloading != null) ...[
          const Text('جارٍ تنزيل الصوتية، يُرجى إبقاء التطبيق مفتوحًا.'),
          LinearProgressIndicator(value: _progress),
        ],
        if (_cached) ...[
          Card(child: ListTile(
            leading: const Icon(Icons.cloud_off_outlined),
            title: const Text('نسخة محفوظة من المكتبة'),
            subtitle: Text('البحث في النسخة المحفوظة حاليًا. يمكن تشغيل المنزّل فقط؛ اضغط تحديث عند عودة الاتصال. آخر تحديث: ${_savedAt?.toLocal().toString().split('.').first ?? 'غير معروف'}'),
          )),
        ],
        if (_error != null) ...[
          Text(_error!),
          TextButton(onPressed: _loading || _downloading != null ? null : () => _load(reset: true), child: const Text('إعادة المحاولة')),
        ],
        if (!_loading && _error == null && _items.isEmpty)
          Padding(padding: const EdgeInsets.all(24), child: Text(_applied.isEmpty ? 'لا توجد صوتيات منشورة حتى الآن.' : 'لا توجد نتائج مطابقة للبحث.')),
        if (!_loading && _items.isNotEmpty && visible.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('لا توجد نتائج مطابقة في القائمة الحالية.')),
        if (visible.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(_applied.category ?? 'جميع الصوتيات', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
        ],
        if (_applied.series != null && visible.isNotEmpty && !_loading && _downloading == null &&
            !_cached && _error == null) ...[
          if (_applied.speaker != null)
            FilledButton.icon(onPressed: () => Navigator.pop(context,
            PublicPlaybackSelection.series(_applied.series!, visible)),
            icon: const Icon(Icons.playlist_play),
            label: Text('تشغيل الدروس المعروضة بالتتابع (${visible.length})')),
          if (_applied.speaker != null && (_next != null || _applied.query.trim().isNotEmpty || _applied.category != null))
            OutlinedButton.icon(onPressed: _playWholeSeries, icon: const Icon(Icons.library_music_outlined),
              label: const Text('تشغيل السلسلة كاملة (حتى 300 درس)')),
          if (_applied.speaker == null) const Text('حدد المتحدث لتشغيل سلسلة واحدة دون خلط السلاسل المتشابهة.'),
        ],
        ])),
        SliverPadding(padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverList.builder(itemCount: visible.length, itemBuilder: (context, index) {
          final item = visible[index];
          final position = _position(item);
          final downloaded = widget.isDownloaded(item);
          final canPlay = _downloading == null && ((!_loading && !_cached && _error == null) || downloaded);
          final favorite = widget.activity?.isFavorite(item.audioUri.toString()) == true;
          final theme = Theme.of(context);
          return Card(key: ValueKey(item.id), elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Riwaq.radius), side: BorderSide(color: theme.dividerColor)),
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              InkWell(onTap: canPlay ? () => _playSingle(item) : null, borderRadius: BorderRadius.circular(12),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(width: 72, height: 72, child: PublicEpisodeCover(episode: item, online: !_cached && _error == null && !_loading)),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, height: 1.4)),
                    if (item.speaker.isNotEmpty) Text(item.speaker, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
                    const SizedBox(height: 4),
                    Text([_duration(item.durationSeconds), if (item.category.isNotEmpty) item.category].join(' · '),
                      maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
                  ])),
                ])),
              if (item.series.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8),
                child: Text(item.seriesNumber > 0 ? '${item.series} · الدرس ${item.seriesNumber}' : item.series,
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall)),
              if (item.description.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8),
                child: Text(item.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall)),
              const SizedBox(height: 6),
              Row(children: [
                FilledButton.tonalIcon(onPressed: canPlay ? () => _playSingle(item) : null,
                  icon: Icon(position > 0 ? Icons.play_arrow : Icons.play_circle_outline),
                  label: Text(position > 0 ? 'استكمال' : 'استماع')),
                const Spacer(),
                if (downloaded) const Icon(Icons.download_done, semanticLabel: 'تم التنزيل')
                else if (item.downloadAllowed && !_cached && _error == null)
                  IconButton(tooltip: 'تنزيل', onPressed: _downloading != null || _loading ? null : () => _download(item), icon: const Icon(Icons.download_outlined)),
                if (widget.onToggleFavorite != null)
                  IconButton(tooltip: favorite ? 'إزالة من المفضلة' : 'حفظ في المفضلة',
                    onPressed: _downloading != null ? null : () {
                      if (widget.onToggleFavorite!(_activityEntry(item))) setState(() {});
                    }, icon: Icon(favorite ? Icons.favorite : Icons.favorite_border)),
              ]),
              if (position > 0) ...[
                Text(_resumeLabel(item), style: theme.textTheme.bodySmall),
                const SizedBox(height: 4),
                LinearProgressIndicator(value: position / (item.durationSeconds * 1000), semanticsLabel: 'تقدم الاستماع'),
              ],
            ])));
          })),
        SliverPadding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          sliver: SliverToBoxAdapter(child: !_loading && !_cached && _error == null && _next != null
            ? OutlinedButton(onPressed: _downloading != null ? null : () => _load(), child: const Text('عرض المزيد'))
            : const SizedBox.shrink())),
      ],
    )),
    ));
  }
}
