import 'dart:async';
import 'package:flutter/material.dart';
import '../data/public_catalog.dart';
import '../data/public_catalog_cache.dart';
import 'ghiras_design.dart';

class PublicCatalogPage extends StatefulWidget {
  const PublicCatalogPage({super.key, required this.catalog, required this.isDownloaded, required this.onDownload});
  final PublicCatalog catalog;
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
  double? _progress;
  String _query = '';
  String? _category, _speaker, _series;

  List<String> _values(String Function(PublicEpisode) field) =>
      (_items.map(field).where((value) => value.isNotEmpty).toSet().toList()..sort());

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
  }

  Future<void> _load({bool reset = false}) async {
    if (_loading || _downloading != null) return;
    final page = reset ? 1 : _next;
    if (page == null) return;
    setState(() { _loading = true; _error = null; });
    try {
      final result = await widget.catalog.fetchPage(page);
      if (!mounted) return;
      setState(() {
        if (reset) {
          _items.clear();
          _category = null;
          _speaker = null;
          _series = null;
        }
        final existing = _items.map((e) => e.id).toSet();
        _items.addAll(result.items.where((e) => existing.add(e.id)));
        _next = result.nextPage;
        _cached = false;
        if (page == 1 || _savedAt == null) _savedAt = DateTime.now();
      });
      try {
        await _cache.write(widget.catalog.origin, _items, _savedAt!);
      } catch (error) {
        debugPrint('[Ghiras/cache] $error');
      }
    } catch (error) {
      debugPrint('[Ghiras/catalog] $error');
      if (mounted) {
        setState(() {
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
  String _duration(int seconds) => seconds < 60 ? '$seconds ثانية' : '${seconds ~/ 60} دقيقة';

  Widget _filter(String label, String? value, List<String> values, ValueChanged<String?> onChanged) =>
    DropdownButtonFormField<String>(
      key: ValueKey((label, value)),
      initialValue: value ?? '', isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [const DropdownMenuItem(value: '', child: Text('الكل')),
        for (final item in values) DropdownMenuItem(value: item, child: Text(item, overflow: TextOverflow.ellipsis))],
      onChanged: _downloading != null ? null : (item) => onChanged(item == '' ? null : item),
    );

  @override
  Widget build(BuildContext context) {
    final visible = _items.where((item) => item.matches(_query) &&
      (_category == null || item.category == _category) &&
      (_speaker == null || item.speaker == _speaker) &&
      (_series == null || item.series == _series)).toList();
    return PopScope(canPop: _downloading == null, child: Scaffold(
    appBar: AppBar(title: const Text('مكتبة غراس العامة'), actions: [
      IconButton(tooltip: 'تحديث', onPressed: _loading || _downloading != null ? null : () => _load(reset: true), icon: const Icon(Icons.refresh)),
    ]),
    body: SafeArea(child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('مجالس مختارة', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(widget.catalog.isLocalDevelopment ? 'وضع اختبار محلي عبر USB — لا توجد خدمة سحابية متصلة.' : 'صوتيات منشورة بعد المراجعة. التشغيل يتطلب اتصالًا بالإنترنت.'),
        const SizedBox(height: 12),
        TextField(onChanged: (value) => setState(() => _query = value), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'بحث في الصوتيات المحمّلة في القائمة')),
        if (_items.isNotEmpty) ...[
          const SizedBox(height: 8),
          _filter('المجال', _category, _values((item) => item.category), (value) => setState(() => _category = value)),
          const SizedBox(height: 8),
          _filter('المتحدث', _speaker, _values((item) => item.speaker), (value) => setState(() => _speaker = value)),
          const SizedBox(height: 8),
          _filter('السلسلة', _series, _values((item) => item.series), (value) => setState(() => _series = value)),
          if (_next != null) const Text('البحث والتصفية في الصفحات المسترجعة؛ اضغط عرض المزيد لتوسيع النتائج.'),
        ],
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
            subtitle: Text('قد لا تعكس أحدث المحتوى. يمكن تشغيل المنزّل فقط حتى يعود الاتصال. آخر تحديث: ${_savedAt?.toLocal().toString().split('.').first ?? 'غير معروف'}'),
          )),
        ],
        if (_error != null) ...[
          Text(_error!),
          TextButton(onPressed: _loading || _downloading != null ? null : () => _load(reset: true), child: const Text('إعادة المحاولة')),
        ],
        if (!_loading && _error == null && _items.isEmpty)
          const Padding(padding: EdgeInsets.all(24), child: Text('لا توجد صوتيات منشورة حتى الآن.')),
        if (!_loading && _items.isNotEmpty && visible.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('لا توجد نتائج مطابقة في القائمة الحالية.')),
        for (final item in visible)
          Card(elevation: 0, child: ListTile(
            leading: SizedBox(width: 46, height: 46, child: GhirasArtwork(seed: item.id, category: item.category)),
            title: Text(item.title),
            subtitle: Text([if (item.speaker.isNotEmpty) item.speaker, if (item.category.isNotEmpty) item.category, if (item.series.isNotEmpty) item.seriesNumber > 0 ? '${item.series} · الدرس ${item.seriesNumber}' : item.series, _duration(item.durationSeconds), if (item.description.isNotEmpty) item.description].join(' · '), maxLines: 3, overflow: TextOverflow.ellipsis),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              if (widget.isDownloaded(item)) const Icon(Icons.download_done, semanticLabel: 'تم التنزيل')
              else if (item.downloadAllowed && !_cached && _error == null) IconButton(tooltip: 'تنزيل للاستماع دون إنترنت', onPressed: _downloading != null || _loading ? null : () => _download(item), icon: const Icon(Icons.download_outlined)),
              Icon(_cached && !widget.isDownloaded(item) ? Icons.cloud_off_outlined : Icons.play_circle_outline),
            ]),
            onTap: _downloading != null || (_cached && !widget.isDownloaded(item)) ? null : () => Navigator.pop(context, item),
          )),
        if (!_loading && !_cached && _error == null && _next != null)
          OutlinedButton(onPressed: _downloading != null ? null : () => _load(), child: const Text('عرض المزيد')),
      ],
    )),
    ));
  }
}
