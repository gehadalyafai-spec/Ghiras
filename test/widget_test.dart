import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghiras/main.dart';
import 'package:ghiras/data/library_store.dart';

class EmptyStore implements LibraryStore {
  @override
  Future<LibrarySnapshot> load() async => const LibrarySnapshot();
  @override
  Future<void> save(LibrarySnapshot snapshot) async {}
  @override
  Future<void> deleteAudio(String id) async {}
  @override
  Future<LocalEpisode> importFile(String title, String source, String extension) => throw UnimplementedError();
  @override
  Future<LocalEpisode> importStream(String title, Stream<List<int>> source, String extension) => throw UnimplementedError();
}

void main() {
  testWidgets('Phone home, library, search and explore', (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(GhirasApp(libraryStore: EmptyStore()));
    await tester.pumpAndSettle();
    expect(find.text('غِراس'), findsOneWidget);
    expect(find.byTooltip('إضافة ملفات محلية'), findsNothing);
    expect(find.text('للقلب\nنصيبٌ من يومك'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('nav-1')));
    await tester.pumpAndSettle();
    if (find.text('مكتبتك خالية الآن').evaluate().isEmpty) {
      await tester.scrollUntilVisible(find.text('مكتبتك خالية الآن'), 120,
        scrollable: find.descendant(of: find.byKey(const PageStorageKey('library-scroll')), matching: find.byType(Scrollable)));
    }
    expect(find.text('مكتبتك خالية الآن'), findsOneWidget);
    expect(find.text('قوائم الاستماع'), findsOneWidget);
    expect(find.text('دفتر الفوائد'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('nav-2')));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('nav-3')));
    await tester.pumpAndSettle();
    expect(find.text('استكشف غِراس'), findsOneWidget);
    expect(find.text('حياة القلب'), findsOneWidget);
    await tester.tap(find.byTooltip('الإعدادات'));
    await tester.pumpAndSettle();
    expect(find.text('المظهر'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'ليلي'));
    await tester.pumpAndSettle();
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode, ThemeMode.dark);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
