import 'dart:async';
import 'dart:ui' show ImageFilter;
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'design/riwaq.dart';
import 'data/library_store.dart';
import 'data/library_directory.dart';
import 'data/home_feed.dart';
import 'design/ghiras_home_page.dart';
import 'design/library_directory_page.dart';
import 'data/app_preferences.dart';
import 'design/ghiras_theme.dart';
import 'design/ghiras_fonts.dart';
import 'design/settings_page.dart';
import 'data/arabic_search.dart';
import 'data/listening_queue.dart';
import 'data/public_resume.dart';
import 'data/public_activity.dart';
import 'design/listening_lists_page.dart';
import 'data/public_catalog.dart';
import 'design/public_catalog_page.dart';
import 'design/listening_seek_bar.dart';
import 'package:animations/animations.dart';
import 'design/ghiras_design.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:flutter/foundation.dart';

const _pine = Color(0xFF173D32);
const _gold = Color(0xFFDBC58F);

const _backgroundRequested = bool.fromEnvironment('GHIRAS_BACKGROUND_AUDIO');
bool _backgroundActive = false;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (_backgroundRequested && !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS)) {
    await JustAudioBackground.init(
      androidNotificationChannelId: 'org.ghiras.ghiras.audio',
      androidNotificationChannelName: 'استماع غراس',
      androidNotificationChannelDescription: 'التحكم في التسجيل الحالي من الإشعارات وشاشة القفل',
      androidNotificationIcon: 'drawable/ghiras_media_notification',
      notificationColor: _pine,
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: false,
      rewindInterval: const Duration(seconds: 10),
      fastForwardInterval: const Duration(seconds: 30),
    );
    _backgroundActive = true;
    debugPrint('[Ghiras/media] Background media controls initialized');
  }
  await GhirasFonts.load();
  runApp(const GhirasApp());
}

class GhirasApp extends StatefulWidget {
  const GhirasApp({super.key, this.libraryStore});
  final LibraryStore? libraryStore;
  @override
  State<GhirasApp> createState() => _GhirasAppState();
}

class _GhirasAppState extends State<GhirasApp> {
  AppPreferences _preferences = const AppPreferences();

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'غِراس',
    debugShowCheckedModeBanner: false,
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: GhirasTheme.build(Brightness.light),
    darkTheme: GhirasTheme.build(Brightness.dark),
    themeMode: GhirasTheme.mode(_preferences.appearance),
    themeAnimationDuration: _preferences.reduceMotion ? Duration.zero : const Duration(milliseconds: 200),
    builder: (context, child) {
      final media = MediaQuery.of(context);
      return MediaQuery(data: media.copyWith(disableAnimations: media.disableAnimations || _preferences.reduceMotion),
        child: child ?? const SizedBox.shrink());
    },
    home: GhirasHome(store: widget.libraryStore, onPreferencesChanged: (value) {
      if (mounted) setState(() => _preferences = value);
    }),
  );
}

class GhirasHome extends StatefulWidget {
  const GhirasHome({super.key, this.store, this.onPreferencesChanged});
  final LibraryStore? store;
  final ValueChanged<AppPreferences>? onPreferencesChanged;
  @override
  State<GhirasHome> createState() => _GhirasHomeState();
}

class _GhirasHomeState extends State<GhirasHome> with WidgetsBindingObserver {
  final _library = <LocalEpisode>[];
  AppPreferences _preferences = const AppPreferences();
  final _favorites = <String>{};
  final _publicActivity = PublicActivity();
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
  final _notes = <ListeningNote>[];
  final _lists = <ListeningList>[];
  final _queue = ListeningQueue();
  final _publicQueueEntries = <String, LocalEpisode>{};
  final _playerRevision = ValueNotifier<int>(0);
  bool _advancing = false;
  bool _editingLists = false;
  bool _playerPageOpen = false;
  StreamSubscription<ProcessingState>? _completionSubscription;
  Timer? _checkpointTimer;
  Timer? _sleepTimer;
  DateTime? _sleepUntil;
  int _libraryFilter = 0;
  String? _categoryFilter;
  int _sortMode = 0;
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
    _checkpointTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _checkpoint();
      unawaited(_advanceQueue());
    });
  }

  Future<void> _restore() async {
    try {
      final saved = await _store.load();
      if (!mounted) return;
      setState(() {
        _library.addAll(saved.episodes);
        _favorites.addAll(saved.favorites);
        _publicActivity.restore(saved.publicActivity);
        _positions.addAll(saved.positions);
        _recent.addAll(saved.recent);
        _notes.addAll(saved.notes);
        _lists.addAll(saved.listeningLists);
        _preferences = saved.preferences;
        _storeReady = true;
      });
      widget.onPreferencesChanged?.call(_preferences);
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
      await _store.save(_snapshot());
    } catch (error) {
      debugPrint('[Ghiras/storage] save: $error');
      _message('تعذر حفظ المكتبة. تحقق من مساحة التخزين.');
    }
  }

  LibrarySnapshot _snapshot() => LibrarySnapshot(
    episodes: List.of(_library), favorites: Set.of(_favorites),
    positions: Map.of(_positions), recent: List.of(_recent), notes: List.of(_notes),
    listeningLists: List.of(_lists), preferences: _preferences,
    publicActivity: _publicActivity.entries,
  );

  void _showSettings() {
    if (!_storeReady || _busy) return;
    unawaited(Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => GhirasSettingsPage(
      preferences: _preferences, backgroundActive: _backgroundActive,
      catalogConfigured: PublicCatalog.configuredUrl.isNotEmpty,
      onChanged: (value) {
        if (!mounted) return;
        setState(() => _preferences = value);
        widget.onPreferencesChanged?.call(value);
        unawaited(_saveLibrary());
      },
    ))));
  }

  bool _isRemote(LocalEpisode episode) => episode.id.startsWith('remote:');

  String _positionKey(LocalEpisode episode) => _isRemote(episode)
      ? PublicResume.keyFor(episode.path) ?? episode.id : episode.id;

  PublicActivityEntry? _activityForLocal(LocalEpisode item, Duration? duration) {
    final url = _isRemote(item) ? item.path : item.downloadKey;
    if (PublicResume.keyFor(url) == null) return null;
    return PublicActivityEntry(url: url, title: item.title, speaker: item.speaker,
      category: item.category, durationSeconds: (duration?.inSeconds ?? 0).clamp(0, 86400).toInt());
  }

  bool _togglePublicFavorite(PublicActivityEntry entry) {
    if (!_storeReady || _busy) return false;
    final changed = _publicActivity.toggle(entry);
    if (changed) {
      setState(() {});
      unawaited(_saveLibrary());
    } else {
      _message('وصلت إلى الحد الأقصى للمفضلة العامة (500 صوتية).');
    }
    return changed;
  }

  int _publicPosition(PublicCatalog catalog, PublicEpisode episode) {
    for (final local in _library) {
      if (local.downloadKey == catalog.downloadKey(episode)) return _positions[local.id] ?? 0;
    }
    return PublicResume.read(_positions, episode.audioUri.toString());
  }

  Future<void> _browsePublicCatalog({String? initialCategory}) async {
    if (_busy || !_storeReady) return;
    _checkpoint(force: true);
    if (PublicCatalog.configuredUrl.isEmpty) {
      _message('المكتبة العامة لم تُربط بالخادم بعد. يمكنك الاستماع إلى ملفاتك المحلية.');
      return;
    }
    PublicCatalog catalog;
    try {
      catalog = PublicCatalog(Uri.parse(PublicCatalog.configuredUrl), allowDebugLoopback: PublicCatalog.debugLoopback);
    } catch (_) {
      _message('عنوان المكتبة العامة غير صالح.');
      return;
    }
    final selected = await Navigator.of(context).push<PublicPlaybackSelection>(MaterialPageRoute<PublicPlaybackSelection>(
      builder: (_) => PublicCatalogPage(
        catalog: catalog,
        initialCategory: initialCategory,
        isDownloaded: (episode) => _library.any((local) => local.downloadKey == catalog.downloadKey(episode)),
        onDownload: (episode, progress) => _downloadPublic(catalog, episode, progress),
        positionMs: (episode) => _publicPosition(catalog, episode),
        activity: _publicActivity,
        onToggleFavorite: _togglePublicFavorite,
        onClearHistory: () {
          _publicActivity.clearHistory(catalog.origin.origin);
          unawaited(_saveLibrary());
        },
      ),
    ));
    if (!mounted || selected == null || selected.episodes.isEmpty || _busy || _advancing) return;
    LocalEpisode resolve(PublicEpisode episode) {
      for (final local in _library) {
        if (local.downloadKey == catalog.downloadKey(episode)) return local;
      }
      return LocalEpisode(episode.title, episode.audioUri.toString(),
        'remote:${episode.id}', speaker: episode.speaker, category: episode.category,
        series: episode.series, seriesNumber: episode.seriesNumber);
    }
    final episodes = selected.episodes.map(resolve).toList();
    if (selected.name == null) {
      final episode = episodes.first;
      await _open(episode);
      return;
    }
    _publicQueueEntries
      ..clear()
      ..addEntries(episodes.where(_isRemote).map((episode) => MapEntry(episode.id, episode)));
    _queue.start(selected.name!, episodes.map((episode) => episode.id));
    _advancing = true;
    try {
      final first = episodes.first;
      await _open(first, atMs: _positions[_positionKey(first)] ?? 0, queued: true, showPlayer: false);
      if (mounted && _current != null) _showPlayer();
    } finally {
      _advancing = false;
    }
  }

  Future<void> _downloadPublic(PublicCatalog catalog, PublicEpisode episode, void Function(double?) progress) async {
    if (_busy || !_storeReady) throw StateError('Library unavailable');
    if (_library.any((local) => local.downloadKey == catalog.downloadKey(episode))) return;
    _checkpoint(force: true);
    setState(() => _busy = true);
    LocalEpisode? saved;
    var committed = false;
    try {
      saved = await catalog.download(episode, _store, onProgress: progress);
      final positions = Map<String, int>.of(_positions);
      final resume = PublicResume.read(positions, episode.audioUri.toString());
      if (resume > 0) positions[saved.id] = resume;
      final updated = LibrarySnapshot(
        episodes: [..._library, saved], favorites: Set.of(_favorites),
        positions: positions, recent: List.of(_recent), notes: List.of(_notes),
        listeningLists: List.of(_lists), preferences: _preferences,
        publicActivity: _publicActivity.entries,
      );
      await _store.save(updated);
      committed = true;
      final downloaded = saved;
      if (mounted) {
        setState(() {
          _library.add(downloaded);
          if (resume > 0) _positions[downloaded.id] = resume;
        });
      }
    } finally {
      if (!committed && saved != null) {
        try { await _store.deleteAudio(saved.id); } catch (error) {
          debugPrint('[Ghiras/download] cleanup: $error');
        }
      }
      if (mounted) setState(() => _busy = false);
    }
  }

  void _checkpoint({bool force = false}) {
    final episode = _current;
    final player = _player;
    if (episode == null || player == null || !_storeReady || _busy) return;
    final key = _positionKey(episode);
    final position = player.processingState == ProcessingState.completed ? 0 : player.position.inMilliseconds;
    final previous = _positions[key] ?? 0;
    if (!force && position != 0 && (position - previous).abs() < 4000) return;
    if (position == previous) return;
    if (_isRemote(episode)) {
      PublicResume.update(_positions, key, position);
    } else {
      _positions[key] = position;
    }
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
        _queue.clear();
        _publicQueueEntries.clear();
        if (mounted) _playerRevision.value++;
        // If a source is changing, wait briefly for that operation before pausing.
        for (var i = 0; i < 30 && _advancing && mounted; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 500));
        }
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
          final dot = file.name.lastIndexOf('.');
          final title = dot > 0 ? file.name.substring(0, dot) : file.name;
          final episode = await _store.importStream(
            title.isEmpty ? file.name : title,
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
      setState(() { _tab = 1; _libraryFilter = 0; _categoryFilter = null; });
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

  Future<void> _manageLists() async {
    if (_busy || !_storeReady) return;
    _editingLists = true;
    ListeningListsResult? result;
    try {
      result = await Navigator.of(context).push<ListeningListsResult>(MaterialPageRoute<ListeningListsResult>(
        builder: (_) => ListeningListsPage(lists: List.of(_lists), episodes: List.of(_library)),
      ));
    } finally {
      _editingLists = false;
    }
    if (!mounted || result == null || _busy) return;
    final saved = result;
    setState(() { _lists.clear(); _lists.addAll(saved.lists); });
    await _saveLibrary();
    final playId = saved.playId;
    if (!mounted || playId == null || _busy) return;
    final list = _lists.firstWhere((item) => item.id == playId);
    await _startOrderedPlayback(list.name, list.episodeIds);
  }

  Future<void> _startOrderedPlayback(String name, Iterable<String> episodeIds) async {
    if (_busy || _advancing || !mounted) return;
    final ids = episodeIds.where((id) => _episodeById(id) != null).toList();
    if (ids.isEmpty) return;
    _publicQueueEntries.clear();
    _queue.start(name, ids);
    _advancing = true;
    try {
      await _open(_episodeById(ids.first)!, atMs: 0, queued: true, showPlayer: false);
      if (mounted && _current != null) _showPlayer();
    } finally {
      _advancing = false;
    }
  }

  Future<void> _advanceQueue({bool skip = false}) async {
    final current = _current;
    final player = _player;
    if (!mounted || _busy || _advancing || _editingLists || !_queue.active || current == null || player == null) return;
    if (!skip && player.processingState != ProcessingState.completed) return;
    final nextId = _queue.nextAfter(current.id);
    if (nextId == null) {
      _queue.clear();
      _publicQueueEntries.clear();
      _playerRevision.value++;
      if (mounted) setState(() {});
      return;
    }
    final next = _episodeById(nextId) ?? _publicQueueEntries[nextId];
    if (next == null) { _queue.clear(); _publicQueueEntries.clear(); return; }
    _advancing = true;
    try {
      await _open(next, atMs: 0, queued: true, showPlayer: false);
    } finally {
      _advancing = false;
    }
  }

  Future<void> _open(LocalEpisode episode, {int? atMs, bool queued = false, bool showPlayer = true}) async {
    if (_busy) return;
    if (!queued) {
      _queue.clear();
      _publicQueueEntries.clear();
    }
    if (_current?.id == episode.id && _player != null && _audioError == null) {
      if (atMs != null) {
        try {
          final player = _player!;
          final end = player.duration?.inMilliseconds;
          final target = end == null ? atMs : atMs.clamp(0, end).toInt();
          await player.seek(Duration(milliseconds: target)).timeout(_loadLimit);
          _checkpoint(force: true);
          if (!queued || _queue.active) unawaited(_play(player));
        } catch (error, stack) {
          _reportAudioError(episode, error, stack);
          return;
        }
      }
      if (mounted) {
        _playerRevision.value++;
        setState(() {});
        if (showPlayer) _showPlayer();
      }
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
    _playerRevision.value++;
    AudioPlayer? player;
    try {
      player = _player ??= AudioPlayer();
      final active = player;
      _completionSubscription ??= active.processingStateStream.listen((state) {
        if (state == ProcessingState.completed) {
          _checkpoint(force: true);
          unawaited(_advanceQueue());
        }
      });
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
      final remote = _isRemote(episode);
      final uri = remote ? Uri.parse(episode.path) : Uri.file(episode.path);
      final total = await (_backgroundActive
          ? active.setAudioSource(AudioSource.uri(
              uri,
              tag: MediaItem(id: episode.id, title: episode.title,
                artist: episode.speaker.isEmpty ? 'غِراس' : episode.speaker,
                album: remote ? 'مكتبة غراس العامة' : episode.category.isEmpty ? 'مكتبتي' : episode.category),
            ))
          : remote ? active.setUrl(episode.path) : active.setFilePath(episode.path)).timeout(_loadLimit);
      final saved = atMs ?? _positions[_positionKey(episode)] ?? 0;
      if (atMs != null) {
        final target = total == null ? atMs :
          (queued && atMs >= total.inMilliseconds - 1000 ? 0 : atMs.clamp(0, total.inMilliseconds).toInt());
        await active.seek(Duration(milliseconds: target)).timeout(_loadLimit);
      } else if (total != null && saved > 0 && saved < total.inMilliseconds - 1000) {
        await active.seek(Duration(milliseconds: saved)).timeout(_loadLimit);
      } else {
        _positions.remove(_positionKey(episode));
      }
      if (!mounted || !identical(_player, active)) return;
      debugPrint('[Ghiras/audio] source ready: ${active.duration}');
      setState(() {
        _current = episode;
        final activity = _activityForLocal(episode, total);
        if (activity != null) _publicActivity.played(activity);
        if (!_isRemote(episode)) {
          _recent.remove(episode.id);
          _recent.insert(0, episode.id);
        }
      });
      _playerRevision.value++;
      unawaited(_saveLibrary());
      if (!queued || _queue.active) unawaited(_play(active));
      if ((atMs != null || remote) && mounted && showPlayer) _showPlayer();
    } catch (error, stack) {
      final failed = player;
      if (failed != null && identical(_player, failed)) {
        _player = null;
        final subscription = _audioErrors;
        _audioErrors = null;
        if (subscription != null) await subscription.cancel();
        await _completionSubscription?.cancel();
        _completionSubscription = null;
        await _releasePlayer(failed);
      }
      _queue.clear();
      _publicQueueEntries.clear();
      _reportAudioError(episode, error, stack);
      if (mounted) _playerRevision.value++;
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
    final completion = _completionSubscription;
    if (completion != null) unawaited(completion.cancel());
    _playerRevision.dispose();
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

  LocalEpisode? _episodeById(String id) {
    for (final episode in _library) {
      if (episode.id == id) return episode;
    }
    return null;
  }

  Future<void> _addNote() async {
    final episode = _current;
    final player = _player;
    if (episode == null || player == null || !_storeReady || _isRemote(episode)) return;
    // Capture the timestamp before the user starts writing.
    final position = player.position.inMilliseconds;
    var draft = '';
    final note = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: const Text('احفظ فائدة'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${episode.title} · ${_PlayerPanel._time(Duration(milliseconds: position))}'),
          const SizedBox(height: 12),
          TextField(
            autofocus: true, maxLines: 4, maxLength: 500,
            onChanged: (value) => draft = value,
            decoration: const InputDecoration(hintText: 'ماذا استفدت من هذه اللحظة؟'),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, draft.trim()), child: const Text('حفظ')),
        ],
      ),
    );
    if (!mounted || note == null || note.isEmpty) return;
    setState(() => _notes.insert(0, ListeningNote(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      episodeId: episode.id, positionMs: position, text: note,
    )));
    await _saveLibrary();
  }

  Future<void> _showNotes({String? episodeId}) async {
    final selected = await showModalBottomSheet<ListeningNote>(
      context: context, useSafeArea: true, isScrollControlled: true, showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, updateSheet) {
          final notes = _notes.where((n) => episodeId == null || n.episodeId == episodeId).toList();
          return SafeArea(top: false, child: SizedBox(
            height: MediaQuery.sizeOf(context).height * .72,
            child: Column(children: [
              ListTile(
                leading: const Icon(Icons.bookmark_border),
                title: const Text('دفتر الفوائد', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                subtitle: Text('${notes.length} فائدة محفوظة'),
              ),
              Expanded(
                child: notes.isEmpty
                    ? const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('احفظ فائدة أثناء الاستماع، وستجدها هنا مع موضعها في الحلقة.', textAlign: TextAlign.center)))
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        itemCount: notes.length,
                        separatorBuilder: (_, _) => const Divider(),
                        itemBuilder: (context, index) {
                          final n = notes[index];
                          final episode = _episodeById(n.episodeId);
                          return ListTile(
                            title: Text(n.text),
                            subtitle: Text('${episode?.title ?? ''} · ${_PlayerPanel._time(Duration(milliseconds: n.positionMs))}'),
                            leading: const Icon(Icons.play_circle_outline),
                            onTap: episode == null ? null : () => Navigator.pop(sheetContext, n),
                            trailing: IconButton(
                              tooltip: 'حذف الفائدة',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () async {
                                final confirmed = await showDialog<bool>(
                                  context: context,
                                  builder: (dialogContext) => AlertDialog(
                                    title: const Text('حذف هذه الفائدة؟'),
                                    actions: [
                                      TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('إلغاء')),
                                      TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('حذف')),
                                    ],
                                  ),
                                );
                                if (!mounted || !sheetContext.mounted || confirmed != true) return;
                                setState(() => _notes.removeWhere((item) => item.id == n.id));
                                updateSheet(() {});
                                await _saveLibrary();
                              },
                            ),
                          );
                        },
                      ),
              ),
            ]),
          ));
        },
      ),
    );
    if (!mounted || selected == null) return;
    final episode = _episodeById(selected.episodeId);
    if (episode != null) {
      await _open(episode, atMs: selected.positionMs);
    }
  }

  Future<void> _closePlayback() async {
    if (_busy || _advancing || _current == null) return;
    _checkpoint(force: true);
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _sleepUntil = null;
    _queue.clear();
    _publicQueueEntries.clear();
    final player = _player;
    setState(() {
      _busy = true;
      _current = null;
      _player = null;
      _audioError = null;
      _failedEpisode = null;
    });
    _playerRevision.value++;
    try {
      await _completionSubscription?.cancel();
      _completionSubscription = null;
      await _audioErrors?.cancel();
      _audioErrors = null;
      if (player != null) {
        try {
          await player.stop().timeout(_loadLimit);
        } finally {
          await _releasePlayer(player);
        }
      }
    } catch (error) {
      debugPrint('[Ghiras/close] $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showPlayer() {
    if (_player == null || _current == null || _playerPageOpen) return;
    _playerPageOpen = true;
    var focusMode = false;
    unawaited(Navigator.of(context).push<void>(MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (pageContext) => ValueListenableBuilder<int>(valueListenable: _playerRevision, builder: (context, revision, child) => StatefulBuilder(builder: (context, updatePage) {
        final player = _player;
        final episode = _current;
        if (player == null || episode == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('مجلس الاستماع')),
            body: Center(child: _audioError == null ? const CircularProgressIndicator() : Text(_audioError!)),
          );
        }
        final background = Riwaq.night;
        final height = MediaQuery.sizeOf(context).height;
        return Scaffold(
          backgroundColor: background,
          appBar: AppBar(
            backgroundColor: Riwaq.night,
            foregroundColor: Colors.white,
            elevation: 0,
            leading: IconButton(
              tooltip: 'تصغير المشغل',
              onPressed: () => Navigator.pop(pageContext),
              icon: const Icon(Icons.keyboard_arrow_down),
            ),
            title: Text(focusMode ? 'خلوة' : 'مجلس الاستماع', style: const TextStyle(fontSize: 17)),
            actions: [
              IconButton(
                tooltip: focusMode ? 'إنهاء الخلوة' : 'وضع الخلوة',
                onPressed: () => updatePage(() => focusMode = !focusMode),
                icon: Icon(focusMode ? Icons.visibility_outlined : Icons.nights_stay_outlined, color: _gold),
              ),
              if (_isRemote(episode)) IconButton(
                tooltip: 'المفضلة العامة',
                onPressed: _busy ? null : () {
                  final entry = _activityForLocal(episode, player.duration);
                  if (entry != null && _togglePublicFavorite(entry)) updatePage(() {});
                },
                icon: Icon(_publicActivity.isFavorite(episode.path) ? Icons.favorite : Icons.favorite_border, color: _gold),
              ),
              if (!_isRemote(episode)) IconButton(
                tooltip: 'المفضلة',
                onPressed: () {
                  setState(() { if (!_favorites.add(episode.id)) _favorites.remove(episode.id); });
                  updatePage(() {});
                  unawaited(_saveLibrary());
                },
                icon: Icon(_favorites.contains(episode.id) ? Icons.favorite : Icons.favorite_border, color: _gold),
              ),
            ],
          ),
          body: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
            begin: Alignment.topRight, end: Alignment.bottomLeft,
            colors: focusMode ? const [Riwaq.night, Color(0xFF090F18)] : const [Color(0xFF4B5968), Riwaq.ink, Riwaq.night],
          )), child: SafeArea(top: false, child: Center(child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 250),
                  child: focusMode
                      ? const Padding(key: ValueKey('focus'), padding: EdgeInsets.symmetric(vertical: 38),
                          child: Column(children: [
                            Icon(Icons.spa_outlined, color: _gold, size: 56),
                            SizedBox(height: 18),
                            Text('وقت للسكينة', style: TextStyle(color: _gold, fontSize: 22, fontWeight: FontWeight.w600)),
                            SizedBox(height: 6),
                            Text('استمع بهدوء دون مشتتات', style: TextStyle(color: Colors.white70)),
                          ]))
                      : ConstrainedBox(key: const ValueKey('artwork'),
                          constraints: BoxConstraints(maxWidth: (height * .32).clamp(140.0, 280.0).toDouble()),
                          child: Container(padding: const EdgeInsets.all(7), decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(color: Colors.white24),
                            boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 28, offset: Offset(0, 14))],
                          ), child: AspectRatio(aspectRatio: 1, child: Stack(fit: StackFit.expand, children: [
                            GhirasArtwork(seed: episode.id, category: episode.category, title: episode.series),
                            const RiwaqArch(),
                          ])))),
                ),
                const SizedBox(height: 18),
                if (!focusMode && episode.category.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(episode.category, style: const TextStyle(color: Riwaq.sand, fontSize: 13))),
                _PlayerPanel(key: ValueKey(episode.id), player: player, episode: episode, onPlay: () => _play(player), background: background, focusMode: focusMode),
                if (_queue.active && _queue.position(episode.id) >= 0) ...[
                  const SizedBox(height: 8),
                  Text('${_queue.name} · ${_queue.position(episode.id) + 1}/${_queue.length}', style: const TextStyle(color: _gold)),
                  if (_queue.nextAfter(episode.id) != null) TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: _gold),
                    onPressed: () => _advanceQueue(skip: true), icon: const Icon(Icons.skip_next), label: const Text('الصوتية التالية')),
                ],
                const SizedBox(height: 14),
                if (!focusMode && !_isRemote(episode))
                  Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
                    OutlinedButton.icon(style: OutlinedButton.styleFrom(foregroundColor: _gold), onPressed: _addNote, icon: const Icon(Icons.bookmark_add_outlined), label: const Text('احفظ فائدة')),
                    OutlinedButton.icon(style: OutlinedButton.styleFrom(foregroundColor: _gold), onPressed: () {
                      Navigator.pop(pageContext);
                      unawaited(_showNotes(episodeId: episode.id));
                    }, icon: const Icon(Icons.menu_book_outlined), label: const Text('فوائد الحلقة')),
                  ]),
                OutlinedButton.icon(style: OutlinedButton.styleFrom(foregroundColor: _gold), onPressed: _showSleepTimer, icon: const Icon(Icons.bedtime_outlined), label: const Text('مؤقت النوم')),
              ]),
            ),
          )))),
        );
      })),
    )).whenComplete(() => _playerPageOpen = false));
  }

  @override
  Widget build(BuildContext context) {
    final destinations = [
      NavigationDestination(icon: Icon(PhosphorIcons.regular.house), selectedIcon: Icon(PhosphorIcons.fill.house), label: 'الرئيسية'),
      NavigationDestination(icon: Icon(PhosphorIcons.regular.books), selectedIcon: Icon(PhosphorIcons.fill.books), label: 'مكتبتي'),
      NavigationDestination(icon: Icon(PhosphorIcons.regular.magnifyingGlass), label: 'بحث'),
      NavigationDestination(icon: Icon(PhosphorIcons.regular.compass), selectedIcon: Icon(PhosphorIcons.fill.compass), label: 'استكشف'),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          Icon(Icons.spa_outlined, color: GhirasTheme.ink(context), size: 30),
          const SizedBox(width: 8),
          Text('غِراس', style: TextStyle(fontWeight: FontWeight.w800, color: GhirasTheme.ink(context))),
        ]),
        actions: [
          IconButton(tooltip: 'الإعدادات', onPressed: _busy || !_storeReady ? null : _showSettings, icon: const Icon(Icons.settings_outlined)),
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
                  backgroundColor: Theme.of(context).scaffoldBackgroundColor,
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
                      _MiniPlayer(player: _player!, episode: _current!, onPlay: () => _play(_player!), onExpand: _showPlayer, onClose: _closePlayback),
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

  void _openCategory(String category) {
    if (PublicCatalog.configuredUrl.isNotEmpty) {
      unawaited(_browsePublicCatalog(initialCategory: category));
      return;
    }
    setState(() {
      _categoryFilter = category;
      _libraryFilter = 0;
      _tab = 1;
    });
  }

  Future<void> _browseDirectory(DirectorySection section) async {
    if (_busy || !_storeReady) return;
    final selection = await Navigator.of(context).push<DirectorySelection>(MaterialPageRoute<DirectorySelection>(
      builder: (_) => LibraryDirectoryPage(episodes: List.of(_library), initialSection: section),
    ));
    if (!mounted || selection == null || selection.episodeIds.isEmpty || _busy) return;
    final seriesName = selection.seriesName;
    if (seriesName != null) {
      await _startOrderedPlayback(seriesName, selection.episodeIds);
    } else {
      final episode = _episodeById(selection.episodeIds.first);
      if (episode != null) {
        await _open(episode);
      }
    }
  }

  int? _parseSeriesNumber(String value) {
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    const persian = '۰۱۲۳۴۵۶۷۸۹';
    var normalized = value.trim();
    for (var i = 0; i < 10; i++) {
      normalized = normalized.replaceAll(arabic[i], '$i').replaceAll(persian[i], '$i');
    }
    return int.tryParse(normalized);
  }

  bool _validSeriesNumber(String value) {
    if (value.trim().isEmpty) return true;
    final parsed = _parseSeriesNumber(value);
    return parsed != null && parsed >= 1 && parsed <= 9999;
  }

  Future<void> _editEpisode(LocalEpisode episode) async {
    if (_busy) return;
    var title = episode.title;
    var speaker = episode.speaker;
    var category = episode.category;
    var series = episode.series;
    var number = episode.seriesNumber == 0 ? '' : episode.seriesNumber.toString();
    final result = await showDialog<LocalEpisode>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(builder: (context, updateDialog) => AlertDialog(
        scrollable: true,
        title: const Text('بيانات الصوتية'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextFormField(initialValue: title, maxLength: 150, onChanged: (value) => updateDialog(() => title = value),
            decoration: const InputDecoration(labelText: 'عنوان الصوتية')),
          TextFormField(initialValue: speaker, maxLength: 100, onChanged: (value) => speaker = value,
            decoration: const InputDecoration(labelText: 'اسم المتحدث (اختياري)')),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: GhirasCategories.entries.any((entry) => entry.$1 == category) ? category : '',
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'المجال'),
            items: [
              const DropdownMenuItem(value: '', child: Text('غير مصنفة')),
              for (final entry in GhirasCategories.entries)
                DropdownMenuItem(value: entry.$1, child: Text(entry.$1, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (value) => updateDialog(() => category = value ?? ''),
          ),
          const SizedBox(height: 12),
          TextFormField(initialValue: series, maxLength: 120,
            onChanged: (value) => updateDialog(() => series = value),
            decoration: const InputDecoration(labelText: 'اسم السلسلة (اختياري)')),
          TextFormField(initialValue: number, keyboardType: TextInputType.number, maxLength: 4,
            enabled: series.trim().isNotEmpty,
            onChanged: (value) => updateDialog(() => number = value),
            decoration: const InputDecoration(labelText: 'رقم الدرس في السلسلة (اختياري)')),
          if (series.trim().isNotEmpty && number.trim().isNotEmpty && !_validSeriesNumber(number))
            const Text('أدخل رقمًا صحيحًا من 1 إلى 9999.'),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إلغاء')),
          FilledButton(onPressed: title.trim().isEmpty || (series.trim().isNotEmpty && !_validSeriesNumber(number)) ? null : () => Navigator.pop(dialogContext,
            episode.withDetails(title: title.trim(), speaker: speaker.trim(), category: category,
              series: series.trim(), seriesNumber: series.trim().isEmpty ? 0 : _parseSeriesNumber(number) ?? 0)),
            child: const Text('حفظ')),
        ],
      )),
    );
    if (!mounted || result == null || _busy) return;
    final index = _library.indexWhere((e) => e.id == episode.id);
    if (index < 0) return;
    setState(() {
      _library[index] = result;
      if (_current?.id == result.id) _current = result;
    });
    await _saveLibrary();
  }

  Future<void> _deleteEpisode(LocalEpisode episode) async {
    if (_busy || !_storeReady) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('حذف الصوتية؟'),
        content: Text('سيُحذف «${episode.title}» من غراس، مع فوائده وموضع استماعه. الملف الأصلي خارج التطبيق لن يُحذف.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('حذف')),
        ],
      ),
    );
    if (!mounted || confirmed != true || _busy) return;
    _checkpoint(force: true);
    setState(() => _busy = true);
    try {
      if (_current?.id == episode.id) {
        final player = _player;
        if (player != null) {
          await player.stop().timeout(_loadLimit);
          await _completionSubscription?.cancel();
          _completionSubscription = null;
          final subscription = _audioErrors;
          _audioErrors = null;
          if (subscription != null) await subscription.cancel();
          await player.dispose().timeout(_loadLimit);
          _player = null;
        }
        if (!mounted) return;
        setState(() { _current = null; _audioError = null; _failedEpisode = null; });
        _queue.clear();
      }
      final snapshot = LibrarySnapshot(
        episodes: _library.where((e) => e.id != episode.id).toList(),
        favorites: Set.of(_favorites)..remove(episode.id),
        positions: Map.of(_positions)..remove(episode.id)..remove(PublicResume.keyFor(episode.downloadKey)),
        recent: _recent.where((id) => id != episode.id).toList(),
        notes: _notes.where((note) => note.episodeId != episode.id).toList(),
        listeningLists: _lists.map((list) => list.copyWith(episodeIds: list.episodeIds.where((id) => id != episode.id).toList())).toList(),
        preferences: _preferences,
        publicActivity: _publicActivity.entries,
      );
      // Commit metadata before removing the private copy.
      await _store.save(snapshot);
      if (!mounted) return;
      setState(() {
        _library.removeWhere((e) => e.id == episode.id);
        _favorites.remove(episode.id);
        _positions.remove(episode.id);
        _positions.remove(PublicResume.keyFor(episode.downloadKey));
        _recent.remove(episode.id);
        _notes.removeWhere((n) => n.episodeId == episode.id);
        _lists.clear();
        _lists.addAll(snapshot.listeningLists);
        if (_queue.active) _queue.remove(episode.id);
        if (_failedEpisode?.id == episode.id) { _failedEpisode = null; _audioError = null; }
      });
      try {
        await _store.deleteAudio(episode.id);
        _message('حُذفت الصوتية من غراس');
      } catch (error) {
        debugPrint('[Ghiras/storage] delete private copy: $error');
        _message('حُذفت من الفهرس، لكن تعذر تحرير مساحة الملف.');
      }
    } catch (error) {
      debugPrint('[Ghiras/storage] delete: $error');
      _message('تعذر حذف الصوتية. لم يُحذف الملف الأصلي.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _explore() => ListView(
    key: const PageStorageKey('explore-scroll'),
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
    children: [
      Text('استكشف غِراس', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: GhirasTheme.ink(context))),
      const SizedBox(height: 8),
      const Text('تصفّح أبواب الخير بحسب ما يحتاجه قلبك.'),
      const SizedBox(height: 14),
      Card(color: GhirasTheme.accentTile(context), elevation: 0, child: ListTile(
        leading: Icon(Icons.cloud_outlined, color: GhirasTheme.ink(context)),
        title: Text('مكتبة غراس العامة', style: TextStyle(fontWeight: FontWeight.bold, color: GhirasTheme.ink(context))),
        subtitle: const Text('استمع إلى الصوتيات المعتمدة عبر الإنترنت'),
        trailing: const Icon(Icons.chevron_left),
        onTap: _busy ? null : _browsePublicCatalog,
      )),
      const SizedBox(height: 14),
      GhirasCategories(onSelected: _openCategory),
      const SizedBox(height: 24),
      const GhirasSection(title: 'دليل مكتبتي', subtitle: 'تصفّح الصوتيات حسب المتحدث أو السلسلة'),
      const SizedBox(height: 10),
      _directoryShortcuts(),
    ],
  );

  Widget _directoryShortcuts() {
    final directory = LibraryDirectory(_library);
    return Column(children: [
      Card(child: ListTile(
        leading: Icon(Icons.person_outline, color: GhirasTheme.ink(context)),
        title: const Text('المتحدثون في مكتبتي'),
        subtitle: Text('${directory.speakers.length} متحدث'),
        trailing: const Icon(Icons.chevron_left),
        onTap: _busy || !_storeReady ? null : () => _browseDirectory(DirectorySection.speakers),
      )),
      Card(child: ListTile(
        leading: Icon(Icons.auto_stories_outlined, color: GhirasTheme.ink(context)),
        title: const Text('السلاسل العلمية والإيمانية'),
        subtitle: Text('${directory.series.length} سلسلة'),
        trailing: const Icon(Icons.chevron_left),
        onTap: _busy || !_storeReady ? null : () => _browseDirectory(DirectorySection.series),
      )),
    ]);
  }

  void _openLibraryFilter(int filter) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() { _categoryFilter = null; _libraryFilter = filter; _tab = 1; });
  }

  Future<void> _openFromHome(LocalEpisode episode) async {
    if (_busy || !_storeReady) return;
    if (_current?.id == episode.id && _player != null && _audioError == null) {
      unawaited(_play(_player!));
      _showPlayer();
      return;
    }
    await _open(episode);
    if (mounted && _current?.id == episode.id) {
      _showPlayer();
    }
  }

  Widget _home() {
    final feed = HomeFeed(_library, _recent);
    final resume = feed.resume;
    return GhirasHomePage(
      feed: feed, ready: _storeReady && !_busy,
      favoriteCount: _favorites.length, noteCount: _notes.length, listCount: _lists.length,
      resumePosition: resume == null ? 0 : _positions[resume.id] ?? 0,
      catalogConfigured: PublicCatalog.configuredUrl.isNotEmpty,
      onImport: _import, onOpen: (episode) => unawaited(_openFromHome(episode)),
      onCategory: _openCategory,
      onLibrary: () => _openLibraryFilter(0),
      onFavorites: () => _openLibraryFilter(1),
      onDownloads: () => _openLibraryFilter(3),
      onNotes: () => unawaited(_showNotes()),
      onLists: () => unawaited(_manageLists()),
      onExplore: () => _selectTab(3),
      onPublicCatalog: () => unawaited(_browsePublicCatalog()),
      onSeriesDirectory: () => unawaited(_browseDirectory(DirectorySection.series)),
      onPlaySeries: (group) => unawaited(_startOrderedPlayback(group.name, group.episodes.map((episode) => episode.id))),
    );
  }

  Widget _libraryPage(bool search) {
    final episodes = _library.where((item) => search
      ? LibraryDirectory.matches(item, _query)
      : (_categoryFilter == null || item.category == _categoryFilter) && (switch (_libraryFilter) {
          1 => _favorites.contains(item.id),
          2 => _recent.contains(item.id),
          3 => item.downloadKey.isNotEmpty,
          _ => true,
        })).toList();
    if (!search && _libraryFilter == 2) {
      episodes.sort((a, b) => _recent.indexOf(a.id).compareTo(_recent.indexOf(b.id)));
    } else if (_sortMode == 1) {
      episodes.sort((a, b) => normalizeArabicSearch(a.title).compareTo(normalizeArabicSearch(b.title)));
    } else {
      episodes.setAll(0, episodes.reversed.toList());
    }
    return ListView(
      key: PageStorageKey(search ? 'search-scroll' : 'library-scroll'),
      padding: const EdgeInsets.all(24),
      children: [
        Text(search ? 'ابحث في مكتبتك' : 'مكتبتي', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: GhirasTheme.ink(context))),
        const SizedBox(height: 16),
        if (search)
          TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'عنوان، متحدث، مجال أو سلسلة',
              border: InputBorder.none,
            ),
          )
        else
          Wrap(spacing: 10, children: [
            ChoiceChip(label: const Text('الكل'), selected: _libraryFilter == 0, onSelected: (_) => setState(() => _libraryFilter = 0)),
            ChoiceChip(label: const Text('المفضلة'), selected: _libraryFilter == 1, onSelected: (_) => setState(() => _libraryFilter = 1)),
            ChoiceChip(label: const Text('الأخيرة'), selected: _libraryFilter == 2, onSelected: (_) => setState(() => _libraryFilter = 2)),
            ChoiceChip(label: const Text('التنزيلات'), selected: _libraryFilter == 3, onSelected: (_) => setState(() => _libraryFilter = 3)),
          ]),
        if (!search) ...[
          if (_categoryFilter != null) Align(alignment: AlignmentDirectional.centerStart, child: InputChip(label: Text(_categoryFilter!), onDeleted: () => setState(() => _categoryFilter = null))),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: Text('${episodes.length} صوتية')),
            PopupMenuButton<int>(tooltip: 'ترتيب الصوتيات', initialValue: _sortMode, onSelected: (v) => setState(() => _sortMode = v), itemBuilder: (_) => const [PopupMenuItem(value: 0, child: Text('الأحدث إضافة')), PopupMenuItem(value: 1, child: Text('حسب العنوان'))], icon: const Icon(Icons.sort)),
          ]),
          const SizedBox(height: 12),
          Card(elevation: 0, child: ListTile(
            leading: Icon(Icons.playlist_play, color: GhirasTheme.ink(context)),
            title: Text('قوائم الاستماع', style: TextStyle(fontWeight: FontWeight.bold, color: GhirasTheme.ink(context))),
            subtitle: Text('${_lists.length} قائمة'),
            trailing: const Icon(Icons.chevron_left), onTap: _busy ? null : _manageLists,
          )),
          Card(
            color: GhirasTheme.accentTile(context),
            elevation: 0,
            child: ListTile(
              leading: Icon(Icons.bookmark_border, color: GhirasTheme.ink(context)),
              title: Text('دفتر الفوائد', style: TextStyle(fontWeight: FontWeight.bold, color: GhirasTheme.ink(context))),
              subtitle: Text('${_notes.length} فائدة محفوظة'),
              trailing: const Icon(Icons.chevron_left),
              onTap: () => _showNotes(),
            ),
          ),
        ],
        const SizedBox(height: 24),
        if (episodes.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Column(children: [
              Icon(Icons.headphones_outlined, size: 56, color: GhirasTheme.ink(context)),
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
    color: GhirasTheme.tile(context),
    surfaceTintColor: Colors.transparent,
    margin: const EdgeInsets.only(bottom: 8),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    elevation: 0,
    child: ListTile(
      leading: SizedBox(width: 48, height: 48, child: GhirasArtwork(seed: episode.id, category: episode.category)),
      title: Text(episode.title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text([
        if (episode.speaker.isNotEmpty) episode.speaker,
        if (episode.category.isNotEmpty) episode.category,
        if (episode.series.isNotEmpty) episode.seriesNumber > 0 ? '${episode.series} · الدرس ${episode.seriesNumber}' : episode.series,
        if (episode.downloadKey.isNotEmpty) 'متاحة دون إنترنت',
        if ((_positions[episode.id] ?? 0) > 0)
          'استكمال من ${_PlayerPanel._time(Duration(milliseconds: _positions[episode.id]!))}',
        if (episode.speaker.isEmpty && episode.category.isEmpty && episode.series.isEmpty && episode.downloadKey.isEmpty && (_positions[episode.id] ?? 0) == 0)
          'ملف محلي',
      ].join(' · '), maxLines: 2, overflow: TextOverflow.ellipsis),
      onTap: _busy ? null : () => _open(episode),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(
          tooltip: 'المفضلة',
          icon: Icon(_favorites.contains(episode.id) ? Icons.favorite : Icons.favorite_border),
          onPressed: _busy ? null : () {
            setState(() { if (!_favorites.add(episode.id)) _favorites.remove(episode.id); });
            unawaited(_saveLibrary());
          },
        ),
        PopupMenuButton<String>(
          enabled: !_busy, tooltip: 'خيارات الصوتية',
          onSelected: (value) {
            if (value == 'edit') { unawaited(_editEpisode(episode)); }
            if (value == 'delete') { unawaited(_deleteEpisode(episode)); }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit', child: Text('تعديل البيانات')),
            PopupMenuItem(value: 'delete', child: Text('حذف الصوتية')),
          ],
        ),
      ]),
    ),
  );
}

class _MiniPlayer extends StatelessWidget {
  const _MiniPlayer({required this.player, required this.episode, required this.onPlay, required this.onExpand, required this.onClose});
  final AudioPlayer player;
  final LocalEpisode episode;
  final Future<void> Function() onPlay;
  final VoidCallback onExpand;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
    child: Material(
      color: Riwaq.ink, borderRadius: BorderRadius.circular(12), clipBehavior: Clip.antiAlias,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        InkWell(
          onTap: onExpand,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            child: Row(children: [
              SizedBox(width: 40, height: 40, child: GhirasArtwork(seed: episode.id, category: episode.category)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(episode.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                Text(episode.speaker.isEmpty ? 'مجلس الاستماع' : episode.speaker, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 12)),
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
              if (MediaQuery.sizeOf(context).width >= 420)
                IconButton(onPressed: onExpand, tooltip: 'توسيع المشغل', icon: const Icon(Icons.keyboard_arrow_up, color: Colors.white)),
              IconButton(onPressed: onClose, tooltip: 'إغلاق المشغل وإيقاف الاستماع', icon: const Icon(Icons.close, color: Colors.white70)),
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
  const _PlayerPanel({super.key, required this.player, required this.episode, required this.onPlay, required this.background, required this.focusMode});
  final Color background;
  final bool focusMode;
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
    return ClipRRect(borderRadius: BorderRadius.circular(20), child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
      child: Container(decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [Colors.white.withValues(alpha: .16), background.withValues(alpha: .36)]),
        borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white24),
      ), child: Material(color: Colors.transparent, child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 18),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(episode.title, textAlign: TextAlign.center, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 24, height: 1.35, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(episode.speaker.isEmpty ? (episode.id.startsWith('remote:') ? 'صوتية عبر الإنترنت' : 'صوتية محلية') : episode.speaker, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 12),
          ListeningSeekBar(player: player, formatTime: _time),
          const SizedBox(height: 12),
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
                  style: IconButton.styleFrom(backgroundColor: Riwaq.sand, foregroundColor: Riwaq.ink, minimumSize: const Size(72, 72), iconSize: 34),
                  onPressed: playing ? () => player.pause() : onPlay,
                  icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                );
              },
            ),
            IconButton(tooltip: 'تقديم 30 ثانية', color: Colors.white, onPressed: () => _seekRelative(30), icon: const Icon(Icons.forward_30)),
            if (!focusMode) StreamBuilder<double>(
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
      ))),
    ));
  }
}
