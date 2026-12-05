import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

void main() {
  testWidgets('Riwaq navigation icons compile and build on the current SDK', (tester) async {
    const icons = <IconData>[
      PhosphorIconsRegular.house,
      PhosphorIconsFill.house,
      PhosphorIconsRegular.books,
      PhosphorIconsFill.books,
      PhosphorIconsRegular.magnifyingGlass,
      PhosphorIconsRegular.compass,
      PhosphorIconsFill.compass,
    ];
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Row(
      children: [for (final icon in icons) Icon(icon)],
    ))));
    expect(find.byType(Icon), findsNWidgets(icons.length));
    expect(tester.takeException(), isNull);
  });
}
