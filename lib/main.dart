import 'dart:async';
import 'data/library_store.dart';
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
  const GhirasApp({super.key, this.libraryStore});
  final LibraryStore? libraryStore;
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
      home: GhirasHome(store: libraryStore),
    );
  }
}

class GhirasHome extends StatefulWidget {
  const GhirasHome({super.key, this.store});
  final LibraryStore? store;
  @override
  State<GhirasHome> createState() => _GhirasHomeState();
}

class _GhirasHomeState extends State<GhirasHome> with WidgetsBindingObserver {
  final _library = <LocalEpisode>[];
  final _favorites = <String>{};
  AudioPlayer? _player;
  LocalEpisode? _current;
  int _tab = 0;
  String _query = '';
  final _searchController = TextEditingController();
  bool _busy = true;
  bool _storeReady = false;
  late final LibraryStore _store;
  final _positions = <String, int>{};
  final _recent = <String>[];
  Timer? _checkpointTimer;
  Timer? _sleepTimer;
  DateTime? _sleepUntil;
  int _libraryFilter = 0;
  String? _audioError;
  LocalEpisode? _failedEpisode;
  StreamSubscription<PlayerException>? _audioErrors;
  static const _loadLimit = Duration(seconds: 15);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _store = widget.store ?? DiskLibraryStore();
    unawaited(_restore());
    _checkpointTimer = Timer.periodic(const Duration(seconds: 5), (_) => _checkpoint());
  }

  Future<void> _restore() async {
    try {
      final saved = await _store.load();
      if (!mounted) return;
      setState(() {
        _library.addAll(saved.episodes);
        _favorites.addAll(saved.favorites);
        _positions.addAll(saved.positions);
        _recent.addAll(saved.recent);
        _storeReady = true;
      });
    } catch (error) {
      debugPrint('[Ghiras/storage] restore: $error');
      _message('تعذر قراءة المكتبة المحفوظة. لم تُعدّل بياناتك.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveLibrary() async {
    if (!_storeReady) return;
    try {
      await _store.save(LibrarySnapshot(
        episodes: List.of(_library), favorites: Set.of(_favorites),
        positions: Map.of(_positions), recent: List.of(_recent),
      ));
    } catch (error) {
      debugPrint('[Ghiras/storage] save: $error');
      _message('تعذر حفظ المكتبة. تحقق من مساحة التخزين.');
    }
  }

  void _checkpoint({bool force = false}) {
    final episode = _current;
    final player = _player;
    if (episode == null || player == null || !_storeReady) return;
    final position = player.processingState == ProcessingState.completed ? 0 : player.position.inMilliseconds;
    final previous = _positions[episode.id] ?? 0;
    if (!force && (position - previous).abs() < 4000) return;
    if (position == previous) return;
    _positions[episode.id] = position;
    unawaited(_saveLibrary());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _checkpoint(force: true);
  }

  void _setSleepTimer(int minutes) {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _sleepUntil = minutes == 0 ? null : DateTime.now().add(Duration(minutes: minutes));
    if (minutes > 0) {
      _sleepTimer = Timer(Duration(minutes: minutes), () async {
        try {
          await _player?.pause().timeout(_loadLimit);
        } catch (error) {
          debugPrint('[Ghiras/audio] sleep pause: $error');
        }
        _checkpoint(force: true);
        _sleepUntil = null;
        _message('انتهى مؤقت النوم.');
      });
    }
    _message(minutes == 0 ? 'أُلغي مؤقت النوم' : 'سيتوقف الاستماع بعد $minutes دقيقة');
  }

  Future<void> _showSleepTimer() async {
    final minutes = await showModalBottomSheet<int>(
      context: context, useSafeArea: true, showDragHandle: true,
      builder: (context) => SafeArea(top: false, child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const ListTile(leading: Icon(Icons.bedtime_outlined), title: Text('مؤقت النوم', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
          if (_sleepUntil != null) ListTile(title: Text('متبقٍ ${_sleepUntil!.difference(DateTime.now()).inMinutes.clamp(0, 120)} دقيقة تقريبًا')),
          for (final value in [15, 30, 45, 60, 90])
            ListTile(title: Text('$value دقيقة'), onTap: () => Navigator.pop(context, value)),
          ListTile(title: const Text('إلغاء المؤقت'), onTap: () => Navigator.pop(context, 0)),
        ]),
      )),
    );
    if (mounted && minutes != null) _setSleepTimer(minutes);
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _import() async {
    if (_busy || !_storeReady) return;
    setState(() => _busy = true);
    var added = 0;
    var failed = 0;
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['mp3', 'm4a', 'wav', 'aac', 'flac'],
      );
      if (!mounted || files.isEmpty) return;
      for (final file in files) {
        final extension = file.extension;
        if (extension == null) { failed++; continue; }
        try {
          final episode = await _store.importStream(
            file.name.replaceFirst(RegExp(r'\.[^.]+
          if (!mounted) return;
          setState(() => _library.add(episode));
          added++;
          await _saveLibrary();
        } catch (error) {
          failed++;
          debugPrint('[Ghiras/storage] import: $error');
        }
      }
      if (!mounted) return;
      setState(() { _tab = 1; _libraryFilter = 0; });
      _message('أضيفت $added ملفات محلية${failed > 0 ? '، وتعذر إضافة $failed' : ''}');
    } catch (error) {
      debugPrint('[Ghiras/storage] picker: $error');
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
    if (_current?.id == episode.id && _player != null) {
      _showPlayer();
      return;
    }
    _checkpoint(force: true);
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
      final total = await active.setFilePath(episode.path).timeout(_loadLimit);
      final saved = _positions[episode.id] ?? 0;
      if (total != null && saved > 0 && saved < total.inMilliseconds - 1000) {
        await active.seek(Duration(milliseconds: saved)).timeout(_loadLimit);
      } else {
        _positions.remove(episode.id);
      }
      if (!mounted || !identical(_player, active)) return;
      debugPrint('[Ghiras/audio] source ready: ${active.duration}');
      setState(() {
        _current = episode;
        _recent.remove(episode.id);
        _recent.insert(0, episode.id);
      });
      unawaited(_saveLibrary());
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
    _checkpoint(force: true);
    WidgetsBinding.instance.removeObserver(this);
    _checkpointTimer?.cancel();
    _sleepTimer?.cancel();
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
            const SizedBox(height: 12),
            OutlinedButton.icon(style: OutlinedButton.styleFrom(foregroundColor: _gold), onPressed: _showSleepTimer, icon: const Icon(Icons.bedtime_outlined), label: const Text('مؤقت النوم')),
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
      const NavigationDestination(icon: Icon(Icons.explore_outlined), selectedIcon: Icon(Icons.explore), label: 'استكشف'),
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
            onPressed: _busy || !_storeReady ? null : _import,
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
                                2 => _libraryPage(true),
                                _ => _explore(),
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

  Widget _explore() => ListView(
    key: const PageStorageKey('explore-scroll'),
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
    children: const [
      Text('استكشف غِراس', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: _pine)),
      SizedBox(height: 8),
      Text('تصفّح أبواب الخير بحسب ما يحتاجه قلبك.'),
      SizedBox(height: 22),
      GhirasCategories(),
      SizedBox(height: 24),
      Text('المتحدثون والسلاسل', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: _pine)),
      SizedBox(height: 8),
      Text('ستظهر هنا السلاسل والمتحدثون بعد اعتماد المكتبة الصوتية.'),
    ],
  );

  LocalEpisode? get _lastEpisode {
    if (_recent.isEmpty) return null;
    for (final episode in _library) {
      if (episode.id == _recent.first) return episode;
    }
    return null;
  }

  Widget _home() => ListView(
    key: const PageStorageKey('home-scroll'),
    padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
    children: [
      const Text('مساحة للروح', style: TextStyle(fontSize: 13, color: Color(0xFF657469), fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      const Text('السلام عليكم', style: TextStyle(fontSize: 30, color: _pine, fontWeight: FontWeight.w800)),
      const SizedBox(height: 16),
      GhirasHero(onImport: _busy || !_storeReady ? null : _import),
      if (_lastEpisode case final episode?) ...[
        const SizedBox(height: 22),
        const GhirasSection(title: 'أكمل استماعك', subtitle: 'عُد إلى حيث توقفت'),
        const SizedBox(height: 10),
        _episodeTile(episode),
      ],
      const SizedBox(height: 30),
      GhirasSection(title: 'مجالات غِراس', subtitle: 'أبواب للخير والمعرفة', action: 'استكشف', onAction: () => _selectTab(3)),
      const SizedBox(height: 12),
      const GhirasCategories(),
      const SizedBox(height: 28),
      GhirasSection(title: 'مكتبتي المحلية', subtitle: 'ملفاتك الصوتية على هذا الجهاز', action: 'عرض الكل', onAction: () => _selectTab(1)),
      const SizedBox(height: 12),
      if (_library.isEmpty)
        GhirasEmpty(onImport: _busy || !_storeReady ? null : _import)
      else
        ..._library.take(3).map(_episodeTile),
      const SizedBox(height: 24),
      const Center(child: Text('غِراس • نسخة محلية تجريبية', style: TextStyle(color: Colors.black54, fontSize: 12))),
    ],
  );

  Widget _libraryPage(bool search) {
    final query = _query.trim().toLowerCase();
    final episodes = _library.where((item) => search
      ? item.title.toLowerCase().contains(query)
      : switch (_libraryFilter) {
          1 => _favorites.contains(item.id),
          2 => _recent.contains(item.id),
          _ => true,
        }).toList();
    if (!search && _libraryFilter == 2) {
      episodes.sort((a, b) => _recent.indexOf(a.id).compareTo(_recent.indexOf(b.id)));
    }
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
            ChoiceChip(label: const Text('الكل'), selected: _libraryFilter == 0, onSelected: (_) => setState(() => _libraryFilter = 0)),
            ChoiceChip(label: const Text('المفضلة'), selected: _libraryFilter == 1, onSelected: (_) => setState(() => _libraryFilter = 1)),
            ChoiceChip(label: const Text('الأخيرة'), selected: _libraryFilter == 2, onSelected: (_) => setState(() => _libraryFilter = 2)),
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
                OutlinedButton.icon(onPressed: _busy || !_storeReady ? null : _import, icon: const Icon(Icons.add), label: const Text('إضافة ملفات محلية')),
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
      subtitle: Text((_positions[episode.id] ?? 0) > 0 ? 'استكمال من ${_PlayerPanel._time(Duration(milliseconds: _positions[episode.id]!))}' : 'ملف محلي'),
      onTap: _busy ? null : () => _open(episode),
      trailing: IconButton(
        tooltip: 'المفضلة',
        icon: Icon(_favorites.contains(episode.id) ? Icons.favorite : Icons.favorite_border),
        onPressed: () {
          setState(() { if (!_favorites.add(episode.id)) _favorites.remove(episode.id); });
          unawaited(_saveLibrary());
        },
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
), ''),
            file.readAsByteStream(),
            extension,
          );
          if (!mounted) return;
          setState(() => _library.add(episode));
          added++;
          await _saveLibrary();
        } catch (error) {
          failed++;
          debugPrint('[Ghiras/storage] import: $error');
        }
      }
      if (!mounted) return;
      setState(() { _tab = 1; _libraryFilter = 0; });
      _message('أضيفت $added ملفات محلية${failed > 0 ? '، وتعذر إضافة $failed' : ''}');
    } catch (error) {
      debugPrint('[Ghiras/storage] picker: $error');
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
    if (_current?.id == episode.id && _player != null) {
      _showPlayer();
      return;
    }
    _checkpoint(force: true);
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
      final total = await active.setFilePath(episode.path).timeout(_loadLimit);
      final saved = _positions[episode.id] ?? 0;
      if (total != null && saved > 0 && saved < total.inMilliseconds - 1000) {
        await active.seek(Duration(milliseconds: saved)).timeout(_loadLimit);
      } else {
        _positions.remove(episode.id);
      }
      if (!mounted || !identical(_player, active)) return;
      debugPrint('[Ghiras/audio] source ready: ${active.duration}');
      setState(() {
        _current = episode;
        _recent.remove(episode.id);
        _recent.insert(0, episode.id);
      });
      unawaited(_saveLibrary());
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
    _checkpoint(force: true);
    WidgetsBinding.instance.removeObserver(this);
    _checkpointTimer?.cancel();
    _sleepTimer?.cancel();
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
            const SizedBox(height: 12),
            OutlinedButton.icon(style: OutlinedButton.styleFrom(foregroundColor: _gold), onPressed: _showSleepTimer, icon: const Icon(Icons.bedtime_outlined), label: const Text('مؤقت النوم')),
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
      const NavigationDestination(icon: Icon(Icons.explore_outlined), selectedIcon: Icon(Icons.explore), label: 'استكشف'),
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
            onPressed: _busy || !_storeReady ? null : _import,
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
                                2 => _libraryPage(true),
                                _ => _explore(),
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

  Widget _explore() => ListView(
    key: const PageStorageKey('explore-scroll'),
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
    children: const [
      Text('استكشف غِراس', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: _pine)),
      SizedBox(height: 8),
      Text('تصفّح أبواب الخير بحسب ما يحتاجه قلبك.'),
      SizedBox(height: 22),
      GhirasCategories(),
      SizedBox(height: 24),
      Text('المتحدثون والسلاسل', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: _pine)),
      SizedBox(height: 8),
      Text('ستظهر هنا السلاسل والمتحدثون بعد اعتماد المكتبة الصوتية.'),
    ],
  );

  LocalEpisode? get _lastEpisode {
    if (_recent.isEmpty) return null;
    for (final episode in _library) {
      if (episode.id == _recent.first) return episode;
    }
    return null;
  }

  Widget _home() => ListView(
    key: const PageStorageKey('home-scroll'),
    padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
    children: [
      const Text('مساحة للروح', style: TextStyle(fontSize: 13, color: Color(0xFF657469), fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      const Text('السلام عليكم', style: TextStyle(fontSize: 30, color: _pine, fontWeight: FontWeight.w800)),
      const SizedBox(height: 16),
      GhirasHero(onImport: _busy || !_storeReady ? null : _import),
      if (_lastEpisode case final episode?) ...[
        const SizedBox(height: 22),
        const GhirasSection(title: 'أكمل استماعك', subtitle: 'عُد إلى حيث توقفت'),
        const SizedBox(height: 10),
        _episodeTile(episode),
      ],
      const SizedBox(height: 30),
      GhirasSection(title: 'مجالات غِراس', subtitle: 'أبواب للخير والمعرفة', action: 'استكشف', onAction: () => _selectTab(3)),
      const SizedBox(height: 12),
      const GhirasCategories(),
      const SizedBox(height: 28),
      GhirasSection(title: 'مكتبتي المحلية', subtitle: 'ملفاتك الصوتية على هذا الجهاز', action: 'عرض الكل', onAction: () => _selectTab(1)),
      const SizedBox(height: 12),
      if (_library.isEmpty)
        GhirasEmpty(onImport: _busy || !_storeReady ? null : _import)
      else
        ..._library.take(3).map(_episodeTile),
      const SizedBox(height: 24),
      const Center(child: Text('غِراس • نسخة محلية تجريبية', style: TextStyle(color: Colors.black54, fontSize: 12))),
    ],
  );

  Widget _libraryPage(bool search) {
    final query = _query.trim().toLowerCase();
    final episodes = _library.where((item) => search
      ? item.title.toLowerCase().contains(query)
      : switch (_libraryFilter) {
          1 => _favorites.contains(item.id),
          2 => _recent.contains(item.id),
          _ => true,
        }).toList();
    if (!search && _libraryFilter == 2) {
      episodes.sort((a, b) => _recent.indexOf(a.id).compareTo(_recent.indexOf(b.id)));
    }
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
            ChoiceChip(label: const Text('الكل'), selected: _libraryFilter == 0, onSelected: (_) => setState(() => _libraryFilter = 0)),
            ChoiceChip(label: const Text('المفضلة'), selected: _libraryFilter == 1, onSelected: (_) => setState(() => _libraryFilter = 1)),
            ChoiceChip(label: const Text('الأخيرة'), selected: _libraryFilter == 2, onSelected: (_) => setState(() => _libraryFilter = 2)),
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
                OutlinedButton.icon(onPressed: _busy || !_storeReady ? null : _import, icon: const Icon(Icons.add), label: const Text('إضافة ملفات محلية')),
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
      subtitle: Text((_positions[episode.id] ?? 0) > 0 ? 'استكمال من ${_PlayerPanel._time(Duration(milliseconds: _positions[episode.id]!))}' : 'ملف محلي'),
      onTap: _busy ? null : () => _open(episode),
      trailing: IconButton(
        tooltip: 'المفضلة',
        icon: Icon(_favorites.contains(episode.id) ? Icons.favorite : Icons.favorite_border),
        onPressed: () {
          setState(() { if (!_favorites.add(episode.id)) _favorites.remove(episode.id); });
          unawaited(_saveLibrary());
        },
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
