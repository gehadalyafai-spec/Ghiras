import 'package:flutter/material.dart';
import '../data/arabic_search.dart';
import '../data/library_directory.dart';
import '../data/library_store.dart';
import 'ghiras_design.dart';
import 'ghiras_theme.dart';

enum DirectorySection { speakers, series }

class DirectorySelection {
  const DirectorySelection(this.episodeIds, {this.seriesName});
  final List<String> episodeIds;
  final String? seriesName;
}

class LibraryDirectoryPage extends StatefulWidget {
  const LibraryDirectoryPage({super.key, required this.episodes, required this.initialSection});
  final List<LocalEpisode> episodes;
  final DirectorySection initialSection;

  @override
  State<LibraryDirectoryPage> createState() => _LibraryDirectoryPageState();
}

class _LibraryDirectoryPageState extends State<LibraryDirectoryPage> {
  late DirectorySection _section = widget.initialSection;
  late final _directory = LibraryDirectory(widget.episodes);
  String _query = '';

  bool _matches(String value) {
    final query = normalizeArabicSearch(_query);
    final text = normalizeArabicSearch(value);
    return query.isEmpty || query.split(' ').every(text.contains);
  }

  Future<void> _details(String name, String subtitle, List<LocalEpisode> episodes, {bool isSeries = false}) async {
    final selected = await Navigator.of(context).push<DirectorySelection>(
      MaterialPageRoute<DirectorySelection>(builder: (_) =>
        _DirectoryDetails(name: name, subtitle: subtitle, episodes: episodes, isSeries: isSeries)),
    );
    if (!mounted || selected == null) return;
    Navigator.pop(context, selected);
  }

  @override
  Widget build(BuildContext context) {
    final speakers = _directory.speakers.where((item) => _matches(item.name)).toList();
    final series = _directory.series.where((item) => _matches('${item.name} ${item.speaker}')).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('دليل المكتبة')),
      body: SafeArea(child: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 12), child: Column(children: [
          SegmentedButton<DirectorySection>(
            segments: const [
              ButtonSegment(value: DirectorySection.speakers, label: Text('المتحدثون'), icon: Icon(Icons.person_outline)),
              ButtonSegment(value: DirectorySection.series, label: Text('السلاسل'), icon: Icon(Icons.auto_stories_outlined)),
            ],
            selected: {_section},
            onSelectionChanged: (value) => setState(() => _section = value.first),
          ),
          const SizedBox(height: 12),
          TextField(onChanged: (value) => setState(() => _query = value),
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'ابحث في الدليل')),
        ])),
        Expanded(child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          itemCount: _section == DirectorySection.speakers ? (speakers.isEmpty ? 1 : speakers.length) : (series.isEmpty ? 1 : series.length),
          itemBuilder: (context, index) {
            if (_section == DirectorySection.speakers) {
              if (speakers.isEmpty) return _empty('لا توجد نتائج. أضف أسماء المتحدثين من بيانات الصوتية.');
              final group = speakers[index];
              return Card(child: ListTile(
                leading: CircleAvatar(backgroundColor: GhirasTheme.accentTile(context), foregroundColor: GhirasTheme.ink(context), child: const Icon(Icons.person_outline)),
                title: Text(group.name),
                subtitle: Text('${group.episodes.length} صوتية'),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => _details(group.name, 'صوتيات المتحدث في مكتبتك', group.episodes),
              ));
            }
            if (series.isEmpty) return _empty('لا توجد نتائج. أضف اسم السلسلة ورقم الدرس من بيانات الصوتية.');
            final group = series[index];
            return Card(child: ListTile(
              leading: SizedBox(width: 50, height: 50, child: GhirasArtwork(seed: group.name)),
              title: Text(group.name),
              subtitle: Text([if (group.speaker.isNotEmpty) group.speaker, '${group.episodes.length} درس'].join(' · ')),
              trailing: const Icon(Icons.chevron_left),
              onTap: () => _details(group.name, group.speaker.isEmpty ? 'سلسلة في مكتبتك' : group.speaker, group.episodes, isSeries: true),
            ));
          },
        )),
      ])),
    );
  }

  Widget _empty(String message) => Padding(padding: const EdgeInsets.all(24),
    child: Text(message, textAlign: TextAlign.center));
}

class _DirectoryDetails extends StatelessWidget {
  const _DirectoryDetails({required this.name, required this.subtitle, required this.episodes, required this.isSeries});
  final String name, subtitle;
  final List<LocalEpisode> episodes;
  final bool isSeries;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(isSeries ? 'السلسلة' : 'المتحدث')),
    body: SafeArea(child: ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      itemCount: episodes.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(padding: const EdgeInsets.only(bottom: 16), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: GhirasTheme.accentTile(context), borderRadius: BorderRadius.circular(24)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(isSeries ? Icons.auto_stories_outlined : Icons.person_outline, size: 38, color: GhirasTheme.ink(context)),
                  const SizedBox(height: 14),
                  Text(name, style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold, color: GhirasTheme.ink(context))),
                  const SizedBox(height: 6),
                  Text(subtitle),
                  Text('${episodes.length} صوتية', style: TextStyle(color: GhirasTheme.muted(context))),
                ]),
              ),
              if (isSeries && episodes.isNotEmpty) ...[
                const SizedBox(height: 12),
                FilledButton.icon(icon: const Icon(Icons.play_arrow), label: const Text('تشغيل السلسلة بالترتيب'),
                  onPressed: () => Navigator.pop(context, DirectorySelection(episodes.map((e) => e.id).toList(), seriesName: name))),
              ],
            ],
          ));
        }
        final episode = episodes[index - 1];
        return Card(child: ListTile(
          leading: isSeries && episode.seriesNumber > 0
            ? CircleAvatar(child: Text('${episode.seriesNumber}'))
            : SizedBox(width: 44, height: 44, child: GhirasArtwork(seed: episode.id, category: episode.category)),
          title: Text(episode.title),
          subtitle: Text([
            if (!isSeries && episode.series.isNotEmpty) episode.series,
            if (episode.category.isNotEmpty) episode.category,
            if (episode.downloadKey.isNotEmpty) 'دون إنترنت',
          ].join(' · ')),
          trailing: const Icon(Icons.play_circle_outline),
          onTap: () => Navigator.pop(context, DirectorySelection([episode.id])),
        ));
      },
    )),
  );
}
