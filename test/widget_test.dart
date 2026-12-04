import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghiras/main.dart';

void main() {
  testWidgets('Arabic home and local library are available', (tester) async {
    await tester.pumpWidget(const GhirasApp());
    await tester.pumpAndSettle();
    expect(find.text('غِراس'), findsOneWidget);
    expect(find.text('للقلب نصيب من يومك'), findsOneWidget);
    expect(find.text('مجالات غِراس'), findsOneWidget);
    await tester.tap(find.widgetWithText(NavigationDestination, 'مكتبتي'));
    await tester.pumpAndSettle();
    expect(find.text('مكتبتك خالية الآن'), findsOneWidget);
    await tester.tap(find.widgetWithText(NavigationDestination, 'بحث'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
  });
}
