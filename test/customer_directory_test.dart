import 'package:dot_tailor/customer_directory.dart';
import 'package:dot_tailor/localisation.dart';
import 'package:dot_tailor/main.dart' show dotTheme;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String? opened;
  String? selected;

  Widget app(String lang, {bool owner = true}) {
    final rtl = lang != 'en';
    return LanguageScope(
        language: lang,
        child: MaterialApp(
          theme: dotTheme(rtl ? Brightness.dark : Brightness.light, rtl: rtl),
          home: Directionality(
            textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
            child: Scaffold(
                body: CustomerDirectory(
              customers: const [
                {'id': 'a', 'name': 'Ali', 'phone': '070 123-4567'},
                {'id': 'b', 'name': 'Safi'},
                {'id': 'c', 'name': 'Hidden', 'archived': true},
              ],
              orders: const [
                {'customer_id': 'a', 'status': 'Trouser stitching'},
                {'customer_id': 'a', 'status': 'Ready'},
                {'customer_id': 'b', 'status': 'Delivered'},
                {'customer_id': 'b', 'status': 'Cancelled'},
              ],
              onOpen: (c) => opened = c['id'],
              onOrder: owner ? (c) => selected = c['id'] : null,
            )),
          ),
        ));
  }

  testWidgets(
      'filters count customers and quick order keeps the right customer',
      (tester) async {
    await tester.pumpWidget(app('en'));
    expect(find.text('Hidden'), findsNothing);
    expect(find.text('No open orders'), findsOneWidget);
    expect(find.text('In production · 1'), findsOneWidget);
    await tester.tap(find.text('Ready for pickup  1'));
    await tester.pumpAndSettle();
    expect(find.text('Safi'), findsNothing);
    await tester.tap(find.byTooltip('New order'));
    expect(selected, 'a');
    expect(opened, isNull);
    await tester.tap(find.text('Ali'));
    expect(opened, 'a');
    await tester.enterText(find.byType(TextField), '۰۷۰۱');
    await tester.pump();
    expect(find.text('Ali'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '999');
    await tester.pump();
    expect(find.text('No matching customers'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.clear));
    await tester.pump();
    expect(find.text('Ali'), findsOneWidget);
  });

  for (final lang in ['ps', 'fa']) {
    testWidgets('narrow RTL directory in $lang respects manager permissions',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(app(lang, owner: false));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.add), findsNothing);
      expect(find.text(translate(lang, 'Customers')), findsOneWidget);
      expect(tester.widget<Text>(find.text('070 123-4567')).textDirection,
          TextDirection.ltr);
      expect(tester.takeException(), isNull);
    });
  }
}
