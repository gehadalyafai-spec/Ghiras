import 'package:flutter/material.dart';
import '../data/library_store.dart';

/// The route edits only a draft. The caller saves before starting playback.
class ListeningListsResult {
  const ListeningListsResult(this.lists, {this.playId});
  final List<ListeningList> lists;
  final String? playId;
}

class ListeningListsPage extends StatefulWidget {
  const ListeningListsPage({super.key, required this.lists, required this.episodes});
  final List<ListeningList> lists;
  final List<LocalEpisode> episodes;
  @override
  State<ListeningListsPage> createState() => _ListeningListsPageState();
}

class _ListeningListsPageState extends State<ListeningListsPage> {
  late final List<ListeningList> _lists = List.of(widget.lists);
  ListeningList? _selected;
  bool _dirty = false;

  void _replace(ListeningList value) {
    final index = _lists.indexWhere((item) => item.id == value.id);
    if (index < 0) return;
    setState(() { _lists[index] = value; _selected = value; _dirty = true; });
  }

  Future<void> _name({ListeningList? list}) async {
    var draft = list?.name ?? '';
    final name = await showDialog<String>(context: context, builder: (dialogContext) => AlertDialog(
      title: Text(list == null ? 'قائمة استماع جديدة' : 'تعديل اسم القائمة'),
      content: TextFormField(initialValue: draft, autofocus: true, maxLength: 80,
        onChanged: (value) => draft = value,
        decoration: const InputDecoration(hintText: 'مثل: مجالس الصباح')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, draft.trim()), child: const Text('حفظ')),
      ],
    ));
    if (!mounted || name == null || name.isEmpty) return;
    if (list != null) {
      _replace(list.copyWith(name: name));
    } else {
      final created = ListeningList(id: DateTime.now().microsecondsSinceEpoch.toString(), name: name);
      setState(() { _lists.add(created); _selected = created; _dirty = true; });
    }
  }

  Future<void> _addEpisodes(ListeningList list) async {
    final chosen = list.episodeIds.toSet();
    final result = await showModalBottomSheet<Set<String>>(
      context: context, useSafeArea: true, isScrollControlled: true, showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(builder: (context, update) => SafeArea(
        top: false, child: SizedBox(height: MediaQuery.sizeOf(context).height * .7, child: Column(children: [
          const ListTile(title: Text('اختر الصوتيات'), subtitle: Text('من مكتبتك المحلية والتنزيلات')),
          Expanded(child: ListView.builder(
            itemCount: widget.episodes.length,
            itemBuilder: (context, index) {
              final episode = widget.episodes[index];
              return CheckboxListTile(value: chosen.contains(episode.id), title: Text(episode.title),
                onChanged: (value) => update(() {
                  if (value == true) { chosen.add(episode.id); } else { chosen.remove(episode.id); }
                }));
            },
          )),
          Padding(padding: const EdgeInsets.all(12), child: FilledButton(
            onPressed: () => Navigator.pop(sheetContext, chosen), child: const Text('اعتماد الاختيار'))),
        ])),
      )),
    );
    if (!mounted || result == null) return;
    _replace(list.copyWith(episodeIds: [
      ...list.episodeIds.where(result.contains),
      ...result.where((id) => !list.episodeIds.contains(id)),
    ]));
  }

  Future<void> _delete(ListeningList list) async {
    final yes = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('حذف القائمة؟'),
      content: const Text('لن تُحذف الصوتيات من مكتبتك.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('حذف')),
      ],
    ));
    if (!mounted || yes != true) return;
    setState(() { _lists.removeWhere((item) => item.id == list.id); _selected = null; _dirty = true; });
  }

  void _finish({String? playId}) =>
      Navigator.pop(context, ListeningListsResult(List.of(_lists), playId: playId));

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    final episodes = {for (final episode in widget.episodes) episode.id: episode};
    return PopScope<ListeningListsResult>(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _finish();
      },
      child: Scaffold(
      appBar: AppBar(
        leading: IconButton(tooltip: 'رجوع', icon: const Icon(Icons.arrow_back),
          onPressed: selected == null ? () => _finish() : () => setState(() => _selected = null)),
        title: Text(selected?.name ?? 'قوائم الاستماع'),
        actions: [TextButton(onPressed: () => _finish(), child: const Text('حفظ وخروج'))],
      ),
      body: SafeArea(child: selected == null
        ? ListView(padding: const EdgeInsets.all(16), children: [
            FilledButton.icon(onPressed: () => _name(), icon: const Icon(Icons.add), label: const Text('قائمة جديدة')),
            if (_lists.isEmpty) const Padding(padding: EdgeInsets.all(24),
              child: Text('اجمع الصوتيات التي تحبها في قائمة واحدة.', textAlign: TextAlign.center)),
            for (final list in _lists)
              Card(child: ListTile(
                leading: const Icon(Icons.playlist_play),
                title: Text(list.name),
                subtitle: Text('${list.episodeIds.length} صوتية'),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => setState(() => _selected = list),
              )),
          ])
        : Column(children: [
            Padding(padding: const EdgeInsets.all(16), child: Wrap(spacing: 8, runSpacing: 8, children: [
              FilledButton.icon(onPressed: selected.episodeIds.isEmpty ? null : () => _finish(playId: selected.id),
                icon: const Icon(Icons.play_arrow), label: const Text('تشغيل القائمة')),
              OutlinedButton.icon(onPressed: () => _addEpisodes(selected),
                icon: const Icon(Icons.playlist_add), label: const Text('إضافة صوتيات')),
              IconButton(tooltip: 'تعديل الاسم', onPressed: () => _name(list: selected), icon: const Icon(Icons.edit_outlined)),
              IconButton(tooltip: 'حذف القائمة', onPressed: () => _delete(selected), icon: const Icon(Icons.delete_outline)),
            ])),
            if (selected.episodeIds.isEmpty) const Expanded(child: Center(child: Text('القائمة فارغة. أضف صوتيات إليها.')))
            else Expanded(child: ReorderableListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
              buildDefaultDragHandles: false,
              itemCount: selected.episodeIds.length,
              onReorderItem: (oldIndex, newIndex) {
                final ids = List<String>.of(selected.episodeIds);
                final id = ids.removeAt(oldIndex);
                ids.insert(newIndex, id);
                _replace(selected.copyWith(episodeIds: ids));
              },
              itemBuilder: (context, index) {
                final id = selected.episodeIds[index];
                return ListTile(key: ValueKey(id),
                  leading: ReorderableDragStartListener(index: index, child: const Icon(Icons.drag_handle)),
                  title: Text(episodes[id]?.title ?? 'صوتية غير متوفرة'),
                  subtitle: Text('${index + 1}'),
                  trailing: IconButton(tooltip: 'إزالة من القائمة', icon: const Icon(Icons.remove_circle_outline),
                    onPressed: () => _replace(selected.copyWith(episodeIds: selected.episodeIds.where((item) => item != id).toList()))),
                );
              },
            )),
          ]),
      ),
    ));
  }
}
