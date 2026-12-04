import 'dart:async';
import 'package:animations/animations.dart';
import 'design/ghiras_design.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart' as cupertino;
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
    final scheme = ColorScheme.fromSeed(seedColor: _pine, surface: _paper);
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
        appBarTheme: const AppBarTheme(backgroundColor: _paper, surfaceTintColor: Colors.transparent, centerTitle: false),
        dividerTheme: const DividerThemeData(color: Color(0xFFE5E3D9)),
        inputDecorationTheme: InputDecorationTheme(
          filled: true, fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
        ),
        snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
        pageTransitionsTheme: PageTransitionsTheme(builders: {
          TargetPlatform.android: const FadeThroughPageTransitionsBuilder(),
          TargetPlatform.windows: const FadeThroughPageTransitionsBuilder(),
          TargetPlatform.iOS: cupertino.CupertinoPageTransitionsBuilder(),
        }),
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
  final _searchController = TextEditingController();
  bool _busy = false;
  bool _onlyFavorites = false;
  String? _audioError;
  LocalEpisode? _failedEpisode;
  StreamSubscription<PlayerException>? _audioErrors;
  static const _loadLimit = Duration(seconds: 15);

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

  Future<void> _releasePlayer(AudioPlayer player) async {
    try {
      await player.dispose().timeout(const Duration(seconds: 5));
    } catch (error) {
      debugPrint('[Ghiras/audio] dispose: $error');
    }
  }

  void _reportAudioError(LocalEpisode episode, Object error, StackTrace stack) {
    debugPrint('[Ghiras/audio] ${error.runtimeType}: $error');
    debugPrintStack(stackTrace: stack);
    if (!mounted) return;
    setState(() {
      _audioError = error is TimeoutException
          ? 'استغرق تجهيز الصوت وقتًا أطول من المتوقع. أعد المحاولة أو جرّب ملفًا آخر.'
          : 'تعذر تشغيل الصوت. تأكد من سلامة الملف وصيغته ثم أعد المحاولة.';
      _failedEpisode = episode;
    });
  }

  Future<void> _open(LocalEpisode episode) async {
    if (_busy) return;
    final previous = _current;
    setState(() {
      _busy = true;
      _audioError = null;
      _failedEpisode = null;
      _current = null;
    });
    AudioPlayer? player;
    try {
      player = _player ??= AudioPlayer();
      final active = player;
      _audioErrors ??= active.errorStream.listen((error) {
        debugPrint('[Ghiras/audio] native error: ${error.code}: ${error.message}');
        final current = _current;
        if (mounted && identical(_player, active) && !_busy && current != null) {
          _reportAudioError(current, error, StackTrace.current);
        }
      });
      // The initial player has no source to stop. On a source change, pause
      // first so the new source cannot start until it is ready.
      if (previous != null) {
        await active.pause().timeout(_loadLimit);
      }
      debugPrint('[Ghiras/audio] loading local source');
      await active.setFilePath(episode.path).timeout(_loadLimit);
      if (!mounted || !identical(_player, active)) return;
      debugPrint('[Ghiras/audio] source ready: ${active.duration}');
      setState(() => _current = episode);
      unawaited(_play(active));
    } catch (error, stack) {
      final failed = player;
      if (failed != null && identical(_player, failed)) {
        _player = null;
        final subscription = _audioErrors;
        _audioErrors = null;
        if (subscription != null) unawaited(subscription.cancel());
        unawaited(_releasePlayer(failed));
      }
      _reportAudioError(episode, error, stack);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _play(AudioPlayer player) async {
    try {
      if (player.processingState == ProcessingState.completed) {
        await player.seek(Duration.zero).timeout(_loadLimit);
      }
      // play() completes when playback ends or pauses; do not time out
      // this future because an episode may last several hours.
      await player.play();
    } catch (error, stack) {
      final current = _current;
      if (current != null && identical(_player, player)) {
        _reportAudioError(current, error, stack);
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    final subscription = _audioErrors;
    if (subscription != null) unawaited(subscription.cancel());
    final player = _player;
    _player = null;
    if (player != null) unawaited(_releasePlayer(player));
    super.dispose();
  }

  bool _desktopLayout(BuildContext context) {
    final platform = Theme.of(context).platform;
    return platform != TargetPlatform.android &&
        platform != TargetPlatform.iOS &&
        MediaQuery.sizeOf(context).width >= 850;
  }

  void _selectTab(int index) {
    if (index == _tab) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _tab = index);
  }

  void _showPlayer() {
    final player = _player;
    final episode = _current;
    if (player == null || episode == null) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: _pine,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (context) => SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: _desktopLayout(context) ? 0 : MediaQuery.sizeOf(context).height * .78),
          child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 38, height: 4, decoration: BoxDecoration(color: Colors.white38, borderRadius: BorderRadius.circular(4))),
            Row(children: [
              const Expanded(child: Text('مجلس الاستماع', style: TextStyle(color: Colors.white70, fontSize: 15))),
              IconButton(tooltip: 'إغلاق المشغل', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white)),
            ]),
            const SizedBox(height: 12),
            ConstrainedBox(constraints: const BoxConstraints(maxWidth: 280), child: const AspectRatio(aspectRatio: 1, child: GhirasArtwork())),
            const SizedBox(height: 24),
            _PlayerPanel(player: player, episode: episode, onPlay: () => _play(player)),
          ]),
        ),
        ),
      ),
    );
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
          final wide = _desktopLayout(context);
          return Row(
            children: [
              if (wide)
                NavigationRail(
                  selectedIndex: _tab,
                  onDestinationSelected: _selectTab,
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
                    if (_audioError != null)
                      MaterialBanner(
                        leading: const Icon(Icons.error_outline),
                        content: Text(_audioError!),
                        actions: [
                          if (_failedEpisode != null)
                            TextButton(
                              onPressed: _busy ? null : () => _open(_failedEpisode!),
                              child: const Text('إعادة المحاولة'),
                            ),
                          TextButton(
                            onPressed: () => setState(() {
                              _audioError = null;
                              _failedEpisode = null;
                            }),
                            child: const Text('إغلاق'),
                          ),
                        ],
                      ),
                    Expanded(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 980),
                          child: PageTransitionSwitcher(
                            duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 280),
                            transitionBuilder: (child, animation, secondaryAnimation) => FadeThroughTransition(
                              animation: animation, secondaryAnimation: secondaryAnimation, fillColor: Colors.transparent, child: child,
                            ),
                            child: KeyedSubtree(
                              key: ValueKey(_tab),
                              child: switch (_tab) {
                                0 => _home(),
                                1 => _libraryPage(false),
                                _ => _libraryPage(true),
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (_current != null && _player != null)
                      _MiniPlayer(player: _player!, episode: _current!, onPlay: () => _play(_player!), onExpand: _showPlayer),
                  ],
                ),
              ),
            ],
          );
        }),
      ),
      bottomNavigationBar: _desktopLayout(context)
          ? null
          : GhirasNavigation(index: _tab, onSelected: _selectTab, destinations: destinations),
    );
  }

  Widget _home() => ListView(
    key: const PageStorageKey('home-scroll'),
    padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
    children: [
      const Text('مساحة للروح', style: TextStyle(fontSize: 13, color: Color(0xFF657469), fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      const Text('السلام عليكم', style: TextStyle(fontSize: 30, color: _pine, fontWeight: FontWeight.w800)),
      const SizedBox(height: 16),
      GhirasHero(onImport: _busy ? null : _import),
      const SizedBox(height: 30),
      GhirasSection(title: 'مجالات غِراس', subtitle: 'أبواب للخير والمعرفة'),
      const SizedBox(height: 12),
      const GhirasCategories(),
      const SizedBox(height: 28),
      GhirasSection(title: 'مكتبتي المحلية', subtitle: 'ملفاتك الصوتية على هذا الجهاز', action: 'عرض الكل', onAction: () => _selectTab(1)),
      const SizedBox(height: 12),
      if (_library.isEmpty)
        GhirasEmpty(onImport: _busy ? null : _import)
      else
        ..._library.take(3).map(_episodeTile),
      const SizedBox(height: 24),
      const Center(child: Text('غِراس • نسخة محلية تجريبية', style: TextStyle(color: Colors.black54, fontSize: 12))),
    ],
  );

  Widget _libraryPage(bool search) {
    final query = _query.trim().toLowerCase();
    final episodes = _library.where((item) =>
      (search ? item.title.toLowerCase().contains(query) : !_onlyFavorites || _favorites.contains(item.path))).toList();
    return ListView(
      key: PageStorageKey(search ? 'search-scroll' : 'library-scroll'),
      padding: const EdgeInsets.all(24),
      children: [
        Text(search ? 'ابحث في مكتبتك' : 'مكتبتي', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: _pine)),
        const SizedBox(height: 16),
        if (search)
          TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'اسم الملف الصوتي',
              border: InputBorder.none,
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
    color: Colors.white,
    surfaceTintColor: Colors.transparent,
    margin: const EdgeInsets.only(bottom: 8),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    elevation: 0,
    child: ListTile(
      leading: const SizedBox(width: 50, height: 50, child: GhirasArtwork()),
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

class _MiniPlayer extends StatelessWidget {
  const _MiniPlayer({required this.player, required this.episode, required this.onPlay, required this.onExpand});
  final AudioPlayer player;
  final LocalEpisode episode;
  final Future<void> Function() onPlay;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
    child: Material(
      color: _pine, borderRadius: BorderRadius.circular(22), clipBehavior: Clip.antiAlias,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        InkWell(
          onTap: onExpand,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(children: [
              const SizedBox(width: 44, height: 44, child: GhirasArtwork()),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(episode.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                const Text('مجلس الاستماع', style: TextStyle(color: Colors.white70, fontSize: 12)),
              ])),
              StreamBuilder<PlayerState>(
                stream: player.playerStateStream, initialData: player.playerState,
                builder: (context, snapshot) {
                  final playing = snapshot.data?.playing == true && snapshot.data?.processingState != ProcessingState.completed;
                  return IconButton.filled(
                    tooltip: playing ? 'إيقاف مؤقت' : 'تشغيل',
                    style: IconButton.styleFrom(backgroundColor: _gold, foregroundColor: _pine),
                    onPressed: playing ? () => player.pause() : onPlay,
                    icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                  );
                },
              ),
              IconButton(onPressed: onExpand, tooltip: 'توسيع المشغل', icon: const Icon(Icons.keyboard_arrow_up, color: Colors.white)),
            ]),
          ),
        ),
        StreamBuilder<Duration>(
          stream: player.positionStream, initialData: player.position,
          builder: (context, snapshot) {
            final total = player.duration?.inMilliseconds ?? 0;
            final fraction = total == 0 ? 0.0 : ((snapshot.data?.inMilliseconds ?? 0) / total).clamp(0.0, 1.0).toDouble();
            return Directionality(textDirection: TextDirection.ltr, child: LinearProgressIndicator(value: fraction, minHeight: 3, color: _gold, backgroundColor: Colors.white12));
          },
        ),
      ]),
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
