import 'dart:async';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:just_audio/just_audio.dart';

const _pine = Color(0xFF173D32);
const _paper = Color(0xFFF8F6EF);
const _gold = Color(0xFFDBC58F);

void main() => runApp(const GhirasApp());

class GhirasApp extends StatelessWidget {
  const GhirasApp({super.key});
  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(seedColor: _pine);
    return MaterialApp(
      title: 'غِراس',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: scheme,
        scaffoldBackgroundColor: _paper,
        appBarTheme: const AppBarTheme(backgroundColor: _paper),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: _paper,
          indicatorColor: scheme.primaryContainer,
        ),
      ),
      home: const GhirasHome(),
    );
  }
}

class LocalEpisode {
  const LocalEpisode(this.title, this.path);
  final String title;
  final String path;
}

class GhirasHome extends StatefulWidget {
  const GhirasHome({super.key});
  @override
  State<GhirasHome> createState() => _GhirasHomeState();
}

class _GhirasHomeState extends State<GhirasHome> {
  final _library = <LocalEpisode>[];
  final _favorites = <String>{};
  AudioPlayer? _player;
  LocalEpisode? _current;
  int _tab = 0;
  String _query = '';
  bool _busy = false;
  bool _onlyFavorites = false;

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _import() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['mp3', 'm4a', 'wav', 'aac', 'flac'],
        allowMultiple: true,
      );
      if (!mounted || result == null) return;
      var added = 0;
      setState(() {
        for (final file in result.files) {
          final path = file.path;
          if (path == null || _library.any((item) => item.path == path)) {
            continue;
          }
          _library.add(LocalEpisode(
            file.name.replaceFirst(RegExp(r'\.[^.]+$'), ''),
            path,
          ));
          added++;
        }
        _tab = 1;
        _onlyFavorites = false;
      });
      _message(added == 0 ? 'لا توجد ملفات جديدة' : 'أضيفت $added ملفات محلية');
    } catch (_) {
      _message('تعذر اختيار الملفات. حاول مرة أخرى.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _open(LocalEpisode episode) async {
    if (_busy) return;
    final player = _player ??= AudioPlayer();
    setState(() {
      _busy = true;
      _current = null;
    });
    try {
      await player.stop();
      await player.setFilePath(episode.path);
      if (!mounted) return;
      setState(() => _current = episode);
      unawaited(_play(player));
    } catch (_) {
      _message('تعذر تشغيل الملف. تأكد من صيغته وإمكانية الوصول إليه.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _play(AudioPlayer player) async {
    try {
      if (player.processingState == ProcessingState.completed) {
        await player.seek(Duration.zero);
      }
      await player.play();
    } catch (_) {
      _message('تعذر استئناف الصوت.');
    }
  }

  @override
  void dispose() {
    final player = _player;
    if (player != null) unawaited(player.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final destinations = [
      const NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'الرئيسية'),
      const NavigationDestination(icon: Icon(Icons.library_books_outlined), selectedIcon: Icon(Icons.library_books), label: 'مكتبتي'),
      const NavigationDestination(icon: Icon(Icons.search), label: 'بحث'),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Row(children: [
          Icon(Icons.spa_outlined, color: _pine, size: 30),
          SizedBox(width: 8),
          Text('غِراس', style: TextStyle(fontWeight: FontWeight.w800, color: _pine)),
        ]),
        actions: [
          IconButton(
            tooltip: 'إضافة ملفات محلية',
            onPressed: _busy ? null : _import,
            icon: const Icon(Icons.add_circle_outline),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(builder: (context, constraints) {
          final wide = constraints.maxWidth >= 850;
          return Row(
            children: [
              if (wide)
                NavigationRail(
                  selectedIndex: _tab,
                  onDestinationSelected: (index) => setState(() => _tab = index),
                  extended: constraints.maxWidth >= 1150,
                  labelType: constraints.maxWidth >= 1150 ? null : NavigationRailLabelType.all,
                  backgroundColor: _paper,
                  destinations: [
                    for (final d in destinations)
                      NavigationRailDestination(icon: d.icon, selectedIcon: d.selectedIcon, label: Text(d.label)),
                  ],
                ),
              Expanded(
                child: Column(
                  children: [
                    if (_busy) const LinearProgressIndicator(),
                    Expanded(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 980),
                          child: switch (_tab) {
                            0 => _home(),
                            1 => _libraryPage(false),
                            _ => _libraryPage(true),
                          },
                        ),
                      ),
                    ),
                    if (_current != null && _player != null)
                      _PlayerPanel(player: _player!, episode: _current!, onPlay: () => _play(_player!)),
                  ],
                ),
              ),
            ],
          );
        }),
      ),
      bottomNavigationBar: MediaQuery.sizeOf(context).width >= 850
          ? null
          : NavigationBar(
              selectedIndex: _tab,
              onDestinationSelected: (index) => setState(() => _tab = index),
              destinations: destinations,
            ),
    );
  }

  Widget _home() => ListView(
    padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
    children: [
      Container(
        padding: const EdgeInsets.all(26),
        decoration: BoxDecoration(
          color: _pine,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.spa_outlined, color: _gold, size: 44),
          const SizedBox(height: 25),
          const Text('للقلب نصيب من يومك', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 30)),
          const SizedBox(height: 10),
          const Text('مواعظ وفوائد إيمانية، في مساحة استماع هادئة.', style: TextStyle(color: Color(0xFFE1E8DE), fontSize: 16, height: 1.8)),
          const SizedBox(height: 22),
          const Text('بلا إعلانات • بلا موسيقى • بلا مقابل', style: TextStyle(color: _gold, fontSize: 13)),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _busy ? null : _import,
            style: FilledButton.styleFrom(backgroundColor: _gold, foregroundColor: _pine),
            icon: const Icon(Icons.audio_file_outlined),
            label: const Text('جرّب بملف صوتي من جهازك'),
          ),
        ]),
      ),
      const SizedBox(height: 28),
      const Text('مجالات غِراس', style: TextStyle(color: _pine, fontWeight: FontWeight.bold, fontSize: 22)),
      const SizedBox(height: 6),
      const Text('تصنيفات مقترحة للمكتبة المستقبلية؛ لم يُنشر محتوى بعد.'),
      const SizedBox(height: 16),
      Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final title in ['رقائق القلوب', 'التوبة والإنابة', 'تزكية النفس', 'أسماء الله الحسنى', 'اليوم الآخر', 'السيرة والقدوات', 'الصبر والابتلاء', 'مجالس العلم'])
            Chip(avatar: const Icon(Icons.spa_outlined, size: 18), label: Text(title)),
        ],
      ),
      const SizedBox(height: 30),
      const Text('مكتبتي المحلية', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: _pine)),
      const SizedBox(height: 12),
      if (_library.isEmpty)
        const Text('أضف ملفًا صوتيًا تملك حق استخدامه لتجربة المشغل.')
      else
        ..._library.take(3).map(_episodeTile),
      const SizedBox(height: 24),
      const Text('نسخة تأسيسية 0.1 — لا اتصال بالسحابة ولا تسجيل دخول.', style: TextStyle(color: Colors.black54)),
    ],
  );

  Widget _libraryPage(bool search) {
    final query = _query.trim().toLowerCase();
    final episodes = _library.where((item) =>
      (search ? item.title.toLowerCase().contains(query) : !_onlyFavorites || _favorites.contains(item.path))).toList();
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(search ? 'ابحث في مكتبتك' : 'مكتبتي', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: _pine)),
        const SizedBox(height: 16),
        if (search)
          TextField(
            onChanged: (value) => setState(() => _query = value),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'اسم الملف الصوتي',
              border: OutlineInputBorder(),
            ),
          )
        else
          Wrap(spacing: 10, children: [
            ChoiceChip(label: const Text('الكل'), selected: !_onlyFavorites, onSelected: (_) => setState(() => _onlyFavorites = false)),
            ChoiceChip(label: const Text('المفضلة'), selected: _onlyFavorites, onSelected: (_) => setState(() => _onlyFavorites = true)),
          ]),
        const SizedBox(height: 24),
        if (episodes.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Column(children: [
              const Icon(Icons.headphones_outlined, size: 56, color: _pine),
              const SizedBox(height: 12),
              Text(_library.isEmpty ? 'مكتبتك خالية الآن' : 'لا توجد نتائج'),
              if (_library.isEmpty) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(onPressed: _busy ? null : _import, icon: const Icon(Icons.add), label: const Text('إضافة ملفات محلية')),
              ],
            ]),
          )
        else
          ...episodes.map(_episodeTile),
      ],
    );
  }

  Widget _episodeTile(LocalEpisode episode) => Card(
    elevation: 0,
    child: ListTile(
      leading: const CircleAvatar(child: Icon(Icons.headphones)),
      title: Text(episode.title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: const Text('ملف محلي'),
      onTap: _busy ? null : () => _open(episode),
      trailing: IconButton(
        tooltip: 'المفضلة',
        icon: Icon(_favorites.contains(episode.path) ? Icons.favorite : Icons.favorite_border),
        onPressed: () => setState(() {
          if (!_favorites.add(episode.path)) _favorites.remove(episode.path);
        }),
      ),
    ),
  );
}

class _PlayerPanel extends StatelessWidget {
  const _PlayerPanel({required this.player, required this.episode, required this.onPlay});
  final AudioPlayer player;
  final LocalEpisode episode;
  final Future<void> Function() onPlay;

  static String _time(Duration d) {
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return hours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
  }

  Future<void> _seekRelative(int seconds) async {
    final duration = player.duration;
    if (duration == null) return;
    final target = (player.position.inMilliseconds + seconds * 1000).clamp(0, duration.inMilliseconds).toInt();
    await player.seek(Duration(milliseconds: target));
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _pine,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(episode.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          StreamBuilder<Duration?>(
            stream: player.durationStream,
            initialData: player.duration,
            builder: (context, duration) => StreamBuilder<Duration>(
              stream: player.positionStream,
              initialData: player.position,
              builder: (context, position) {
                final total = duration.data ?? Duration.zero;
                final current = position.data ?? Duration.zero;
                final max = total.inMilliseconds > 0 ? total.inMilliseconds.toDouble() : 1.0;
                return Column(children: [
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Slider(
                      min: 0, max: max,
                      value: current.inMilliseconds.toDouble().clamp(0.0, max).toDouble(),
                      activeColor: _gold,
                      inactiveColor: Colors.white24,
                      onChanged: total == Duration.zero ? null : (value) => player.seek(Duration(milliseconds: value.round())),
                    ),
                  ),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text(_time(current), style: const TextStyle(color: Colors.white70)),
                    Text(_time(total), style: const TextStyle(color: Colors.white70)),
                  ]),
                ]);
              },
            ),
          ),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(tooltip: 'رجوع 10 ثوانٍ', color: Colors.white, onPressed: () => _seekRelative(-10), icon: const Icon(Icons.replay_10)),
            StreamBuilder<PlayerState>(
              stream: player.playerStateStream,
              initialData: player.playerState,
              builder: (context, snapshot) {
                final state = snapshot.data;
                final playing = state?.playing == true && state?.processingState != ProcessingState.completed;
                return IconButton.filled(
                  tooltip: playing ? 'إيقاف مؤقت' : 'تشغيل',
                  style: IconButton.styleFrom(backgroundColor: _gold, foregroundColor: _pine),
                  onPressed: playing ? () => player.pause() : onPlay,
                  icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                );
              },
            ),
            IconButton(tooltip: 'تقديم 30 ثانية', color: Colors.white, onPressed: () => _seekRelative(30), icon: const Icon(Icons.forward_30)),
            StreamBuilder<double>(
              stream: player.speedStream,
              initialData: player.speed,
              builder: (context, speed) => PopupMenuButton<double>(
                tooltip: 'سرعة الاستماع',
                initialValue: speed.data,
                onSelected: (value) => player.setSpeed(value),
                itemBuilder: (_) => [
                  for (final value in [0.75, 1.0, 1.25, 1.5, 2.0])
                    PopupMenuItem(value: value, child: Text('${value}x')),
                ],
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Text('${speed.data ?? 1.0}x', style: const TextStyle(color: _gold)),
                ),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}
