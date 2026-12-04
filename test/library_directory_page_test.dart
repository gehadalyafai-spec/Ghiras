import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghiras/data/library_store.dart';
import 'package:ghiras/design/library_directory_page.dart';

void main() {
  testWidgets('series page orders lessons and returns ordered selection', (tester) async {
    const first = LocalEpisode('الدرس الأول', 'a', 'a', speaker: 'متحدث', series: 'زاد القلب', seriesNumber: 1);
    const second = LocalEpisode('الدرس الثاني', 'b', 'b', speaker: 'متحدث', series: 'زاد القلب', seriesNumber: 2);
    DirectorySelection? result;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) => Scaffold(
      body: TextButton(onPressed: () async {
        result = await Navigator.of(context).push<DirectorySelection>(
          MaterialPageRoute<DirectorySelection>(builder: (_) => const LibraryDirectoryPage(
            episodes: [second, first], initialSection: DirectorySection.series,
          )),
        );
      }, child: const Text('فتح')),
    ))));
    await tester.tap(find.text('فتح'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('زاد القلب'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('الدرس الأول')).dy,
      lessThan(tester.getTopLeft(find.text('الدرس الثاني')).dy));
    await tester.tap(find.text('تشغيل السلسلة بالترتيب'));
    await tester.pumpAndSettle();
    expect(result?.episodeIds, ['a', 'b']);
    expect(result?.seriesName, 'زاد القلب');
    expect(tester.takeException(), isNull);
  });
}
