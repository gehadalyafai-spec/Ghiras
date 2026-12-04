import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghiras/data/home_feed.dart';
import 'package:ghiras/data/library_store.dart';
import 'package:ghiras/design/ghiras_home_page.dart';
import 'package:ghiras/design/ghiras_theme.dart';

void main() {
  testWidgets('populated phone home routes favorites and resume', (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const a = LocalEpisode('درس محفوظ', 'a', 'a', speaker: 'متحدث');
    const b = LocalEpisode('درس جديد', 'b', 'b', series: 'زاد');
    String? action;
    void noop() {}
    await tester.pumpWidget(MaterialApp(theme: GhirasTheme.build(Brightness.light),
      home: Scaffold(body: Directionality(textDirection: TextDirection.rtl,
        child: GhirasHomePage(feed: HomeFeed([a, b], ['a']), ready: true,
          favoriteCount: 1, noteCount: 2, listCount: 0, resumePosition: 62000,
          catalogConfigured: false, onImport: noop, onOpen: (e) => action = e.id,
          onCategory: (_) {}, onLibrary: noop, onFavorites: () => action = 'favorites',
          onDownloads: noop, onNotes: noop, onLists: noop, onExplore: noop,
          onPublicCatalog: noop, onSeriesDirectory: noop, onPlaySeries: (_) {},
        ),
      )),
    ));
    expect(find.text('آخر موضع محفوظ: 01:02'), findsOneWidget);
    await tester.tap(find.text('متابعة الاستماع'));
    expect(action, 'a');
    await tester.tap(find.text('المفضلة'));
    expect(action, 'favorites');
    expect(tester.takeException(), isNull);
  });
}
