import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghiras/design/ghiras_design.dart';

void main() {
  test('cover identity follows category and is deterministic', () {
    expect(GhirasArtwork.variantFor('a', 'رقائق القلوب'), 0);
    expect(GhirasArtwork.variantFor('b', 'رقائق القلوب'), 0);
    expect(GhirasArtwork.variantFor('a', 'مجالس العلم'), 7);
    expect(GhirasArtwork.variantFor('episode', ''), GhirasArtwork.variantFor('episode', ''));
  });
  testWidgets('covers render at small and large sizes', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: Column(children: [
      SizedBox(width: 40, height: 40, child: GhirasArtwork(seed: 'a')),
      SizedBox(width: 240, height: 240, child: GhirasArtwork(seed: 'b', title: 'زاد القلب')),
    ]))));
    expect(tester.takeException(), isNull);
  });
}
