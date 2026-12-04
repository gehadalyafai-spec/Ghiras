import 'package:flutter/material.dart';
import '../data/public_activity.dart';
import '../data/public_catalog.dart';
import 'ghiras_design.dart';

class PublicActivityPage extends StatefulWidget {
  const PublicActivityPage({super.key, required this.catalog, required this.activity,
    required this.favorites, required this.isDownloaded, required this.onToggleFavorite,
    required this.onClearHistory});
  final PublicCatalog catalog;
  final PublicActivity activity;
  final bool favorites;
  final bool Function(PublicEpisode) isDownloaded;
  final bool Function(PublicActivityEntry) onToggleFavorite;
  final VoidCallback onClearHistory;

  @override
  State<PublicActivityPage> createState() => _PublicActivityPageState();
}

class _PublicActivityPageState extends State<PublicActivityPage> {
  bool _busy = false;

  Future<void> _open(PublicActivityEntry item) async {
    if (_busy) return;
    final local = PublicEpisode(id: item.id, title: item.title, speaker: item.speaker,
      description: '', durationSeconds: item.durationSeconds > 0 ? item.durationSeconds : 1,
      audioUri: widget.catalog.origin.resolve('/v1/audio/' + item.id), downloadAllowed: false,
      category: item.category);
    if (widget.isDownloaded(local)) {
      Navigator.pop(context, local);
      return;
    }
    setState(() => _busy = true);
    try {
      final fresh = await widget.catalog.fetchEpisode(item.id);
      if (!mounted) return;
      if (fresh == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('هذه الصوتية لم تعد متاحة في المكتبة العامة.')));
      } else {
        Navigator.pop(context, fresh);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر الاتصال للتحقق من توفر التسجيل.')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clear() async {
    final confirmed = await showDialog<bool>(context: context, builder: (dialog) => AlertDialog(
      title: const Text('مسح سجل الاستماع العام؟'),
      content: const Text('لن تُحذف التنزيلات أو المفضلة أو مواضع الاستماع.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('إلغاء')),
        TextButton(onPressed: () => Navigator.pop(dialog, true), child: const Text('مسح السجل')),
      ],
    ));
    if (!mounted || confirmed != true) return;
    widget.onClearHistory();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final entries = widget.activity.forOrigin(widget.catalog.origin.origin, favorites: widget.favorites);
    return Scaffold(appBar: AppBar(title: Text(widget.favorites ? 'المفضلة العامة' : 'سجل الاستماع العام'),
      actions: [if (!widget.favorites && entries.isNotEmpty) IconButton(
        tooltip: 'مسح السجل', onPressed: _busy ? null : _clear, icon: const Icon(Icons.delete_outline))]),
      body: SafeArea(child: Column(children: [
        if (_busy) const LinearProgressIndicator(),
        const Padding(padding: EdgeInsets.all(12), child: Text('محفوظ على هذا الجهاز فقط. التسجيلات غير المنزلة تحتاج إلى اتصال للتحقق من إتاحتها.')),
        Expanded(child: entries.isEmpty
          ? const Center(child: Text('لا توجد صوتيات في هذه القائمة.'))
          : ListView.builder(padding: const EdgeInsets.all(12), itemCount: entries.length,
            itemBuilder: (context, index) {
              final item = entries[index];
              return Card(child: ListTile(
                leading: SizedBox(width: 48, height: 48, child: GhirasArtwork(seed: item.id, category: item.category)),
                title: Text(item.title), subtitle: Text([item.speaker, item.category,
                  if (!widget.favorites && item.playedAt > 0) MaterialLocalizations.of(context).formatShortDate(DateTime.fromMillisecondsSinceEpoch(item.playedAt))
                ].where((value) => value.isNotEmpty).join(' · ')),
                trailing: IconButton(tooltip: item.favorite ? 'إزالة من المفضلة' : 'إضافة للمفضلة',
                  onPressed: _busy ? null : () { if (widget.onToggleFavorite(item)) setState(() {}); },
                  icon: Icon(item.favorite ? Icons.favorite : Icons.favorite_border)),
                onTap: _busy ? null : () => _open(item),
              ));
            })),
      ])));
  }
}
