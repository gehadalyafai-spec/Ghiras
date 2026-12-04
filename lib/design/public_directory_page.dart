import 'dart:async';
import 'package:flutter/material.dart';
import '../data/public_catalog.dart';
import 'ghiras_design.dart';

class PublicDirectoryPage extends StatefulWidget {
  const PublicDirectoryPage({super.key, required this.catalog, required this.kind});
  final PublicCatalog catalog;
  final PublicDirectoryKind kind;
  @override
  State<PublicDirectoryPage> createState() => _PublicDirectoryPageState();
}

class _PublicDirectoryPageState extends State<PublicDirectoryPage> {
  final _items = <PublicDirectoryEntry>[];
  int? _next = 1;
  bool _loading = false;
  bool _failed = false;

  String get _title => switch (widget.kind) {
    PublicDirectoryKind.categories => 'مجالات المكتبة',
    PublicDirectoryKind.speakers => 'المتحدثون',
    PublicDirectoryKind.series => 'السلاسل',
  };

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final page = _next;
    if (_loading || page == null) return;
    setState(() { _loading = true; _failed = false; });
    try {
      final result = await widget.catalog.fetchDirectory(widget.kind, page);
      if (!mounted) return;
      setState(() {
        final seen = _items.map((item) => (item.name, item.speaker)).toSet();
        _items.addAll(result.items.where((item) => seen.add((item.name, item.speaker))));
        _next = result.nextPage;
      });
    } catch (error) {
      debugPrint('[Ghiras/directory] $error');
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(_title)),
    body: SafeArea(child: ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _items.length + 1,
      itemBuilder: (context, index) {
        if (index == _items.length) {
          if (_loading) return const LinearProgressIndicator();
          if (_failed) return TextButton(onPressed: _load, child: const Text('تعذر الاتصال — إعادة المحاولة'));
          if (_items.isEmpty) return const Padding(padding: EdgeInsets.all(16), child: Text('لا يوجد محتوى منشور في هذا القسم.'));
          if (_next != null) return OutlinedButton(onPressed: _load, child: const Text('عرض المزيد'));
          return const SizedBox.shrink();
        }
        final item = _items[index];
        return Card(child: ListTile(
          leading: SizedBox(width: 48, height: 48, child: GhirasArtwork(
            seed: '${item.name}:${item.speaker}', category: widget.kind == PublicDirectoryKind.categories ? item.name : '')),
          title: Text(item.name),
          subtitle: Text([
            if (widget.kind == PublicDirectoryKind.series) item.speaker.isEmpty ? 'متحدث غير محدد' : item.speaker,
            '${item.total} صوتية', '${item.seconds ~/ 60} دقيقة',
          ].join(' · ')),
          trailing: const Icon(Icons.chevron_left),
          onTap: () => Navigator.pop(context, item.filter(widget.kind)),
        ));
      },
    )),
  );
}
