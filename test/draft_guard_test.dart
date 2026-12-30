import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dot_tailor/localisation.dart';
import 'package:dot_tailor/measurement_studio.dart';
import 'package:dot_tailor/order_editor.dart';

Future<void> open(WidgetTester tester, Widget page) async {
  await tester.pumpWidget(LanguageScope(
      language: 'en',
      child: MaterialApp(
          home: Builder(
              builder: (context) => Scaffold(
                  body: TextButton(
                      onPressed: () => Navigator.push(
                          context, MaterialPageRoute(builder: (_) => page)),
                      child: const Text('Open')))))));
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Back preserves edits until discard is confirmed', (t) async {
    await open(
        t,
        const MeasurementStudio(
            customer: 'Demo',
            unit: 'cm',
            garment: 'Perahan Tunban',
            notes: '',
            old: {}));
    await t.enterText(find.byKey(const ValueKey('qad')), '۳۲½');
    await t.pumpAndSettle();
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    await t.tap(find.text('Keep editing'));
    await t.pumpAndSettle();
    expect(
        t
            .widget<TextFormField>(find.byKey(const ValueKey('qad')))
            .controller!
            .text,
        '۳۲½');
    await t.pageBack();
    await t.pumpAndSettle();
    await t.tap(find.text('Discard'));
    await t.pumpAndSettle();
    expect(find.text('Open'), findsOneWidget);
  });
  testWidgets(
      'Order back moves one step before offering to discard changed values',
      (t) async {
    await open(
        t,
        const OrderEditor(customer: 'Demo', currency: 'AFN', measurements: [
          {
            'id': 'm',
            'garment': 'Perahan Tunban',
            'unit': 'in',
            'values': {'qad': 34}
          }
        ], employees: []));
    expect(find.text('Delivery and payment'), findsOneWidget);
    await t.enterText(find.byType(TextFormField).first, '3');
    await t.pumpAndSettle();
    await t.pageBack();
    await t.pumpAndSettle();
    expect(find.text('Garment and measurements'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('Discard'), findsOneWidget);
  });
}
