import 'dart:async';
import 'package:flutter/material.dart';
import '../data/public_catalog.dart';
import 'ghiras_design.dart';

class PublicCatalogPage extends StatefulWidget {
  const PublicCatalogPage({super.key, required this.catalog});
  final PublicCatalog catalog;
  @override
  State<PublicCatalogPage> createState() => _PublicCatalogPageState();
}
class _PublicCatalogPageState extends State<PublicCatalogPage> {
  final _items = <PublicEpisode>[];
  int? _next = 1;
  bool _loading = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }
  Future<void> _load({bool reset = false}) async {
    if (_loading) return;
    final page = reset ? 1 : _next;
    if (page == null) return;
    setState(() { _loading = true; _error = null; });
    try {
      final result = await widget.catalog.fetchPage(page);
      if (!mounted) return;
      setState(() {
        if (reset) _items.clear();
        final existing = _items.map((e) => e.id).toSet();
        _items.addAll(result.items.where((e) => existing.add(e.id)));
        _next = result.nextPage;
      });
    } catch (error) {
      debugPrint('[Ghiras/catalog] $error');
      if (mounted) setState(() => _error = 'تعذر الاتصال بالمكتبة. تحقق من الإنترنت وأعد المحاولة.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
  String _duration(int seconds) => seconds < 60 ? '$seconds ثانية' : (seconds ~/ 60).toString()+' دقيقة';

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('مكتبة غراس العامة'), actions: [
      IconButton(tooltip: 'تحديث', onPressed: _loading ? null : () => _load(reset: true), icon: const Icon(Icons.refresh)),
    ]),
    body: SafeArea(child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('مجالس مختارة', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text('صوتيات منشورة بعد المراجعة. التشغيل يتطلب اتصالًا بالإنترنت.'),
        const SizedBox(height: 16),
        if (_loading) const LinearProgressIndicator(),
        if (_error != null) ...[
          Text(_error!),
          TextButton(onPressed: _loading ? null : () => _load(reset: true), child: const Text('إعادة المحاولة')),
        ],
        if (!_loading && _error == null && _items.isEmpty)
          const Padding(padding: EdgeInsets.all(24), child: Text('لا توجد صوتيات منشورة حتى الآن.')),
        for (final item in _items)
          Card(elevation: 0, child: ListTile(
            leading: SizedBox(width: 46, height: 46, child: GhirasArtwork(seed: item.id)),
            title: Text(item.title),
            subtitle: Text([if (item.speaker.isNotEmpty) item.speaker, _duration(item.durationSeconds), if (item.description.isNotEmpty) item.description].join(' · '), maxLines: 3, overflow: TextOverflow.ellipsis),
            trailing: const Icon(Icons.play_circle_outline),
            onTap: () => Navigator.pop(context, item),
          )),
        if (!_loading && _error == null && _next != null)
          OutlinedButton(onPressed: () => _load(), child: const Text('عرض المزيد')),
      ],
    )),
  );
}
