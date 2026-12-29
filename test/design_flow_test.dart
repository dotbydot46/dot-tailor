import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dot_tailor/garment_preferences.dart';
import 'package:dot_tailor/main.dart';
import 'package:dot_tailor/measurement_studio.dart';
import 'package:dot_tailor/order_editor.dart';

void main() {
  for (final lang in ['ps', 'fa', 'en']) {
    testWidgets('compact design review and grouped choices in $lang',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 730));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final selections = {
        for (final f in styleFields) f.key: f.choices.keys.first
      };
      bool edited = false;
      Widget view(bool review) => MaterialApp(
          theme: dotTheme(lang == 'fa' ? Brightness.dark : Brightness.light,
              rtl: lang != 'en'),
          home: Directionality(
              textDirection:
                  lang == 'en' ? TextDirection.ltr : TextDirection.rtl,
              child: Scaffold(
                  body: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: StatefulBuilder(
                          builder: (_, setState) => StylePreferences(
                              lang: lang,
                              values: selections,
                              readOnly: review,
                              initiallyExpanded: true,
                              onEdit: () => edited = true,
                              onChanged: (key, v) => setState(() {
                                    if (v.isEmpty) {
                                      selections.remove(key);
                                    } else {
                                      selections[key] = v;
                                    }
                                  })))))));
      await tester.pumpWidget(view(true));
      await tester.pumpAndSettle();
      expect(
          find.byType(CustomPaint).evaluate().length, greaterThanOrEqualTo(11));
      expect(
          find.byKey(const ValueKey('style:card_pattern:arch')), findsNothing);
      await tester.tap(find.byIcon(Icons.edit_outlined));
      expect(edited, isTrue);
      await tester.pumpWidget(view(false));
      await tester.pumpAndSettle();
      for (int i = 0; i < 4; i++) {
        await tester.tap(find.byKey(ValueKey('group:$i')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      await tester.tap(find.byKey(const ValueKey('group:1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('style:sleeve:card_closed')));
      await tester.pumpAndSettle();
      expect(selections['sleeve'], 'card_closed');
      expect(selections['collar'], 'round');
    });
  }
  testWidgets('failed measurement stays editable and can retry',
      (tester) async {
    int calls = 0;
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (ctx) => Scaffold(
                body: TextButton(
                    onPressed: () => Navigator.push(
                        ctx,
                        MaterialPageRoute(
                            builder: (_) => MeasurementStudio(
                                customer: 'Demo',
                                unit: 'cm',
                                garment: 'Perahan Tunban',
                                notes: 'Keep this',
                                old: const {'qad': 90},
                                onSave: (row) async {
                                  calls++;
                                  if (calls == 1) throw Exception();
                                  return row;
                                }))),
                    child: const Text('Open'))))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save new measurement version'));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(find.text('Demo'), findsOneWidget);
    await tester.tap(find.text('Save new measurement version'));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.text('Open'), findsOneWidget);
  });
  testWidgets(
      'failed order retains review and retries without dropping the fitting',
      (tester) async {
    final attempts = <OrderRow>[];
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (ctx) => Scaffold(
                body: TextButton(
                    onPressed: () => Navigator.push(
                        ctx,
                        MaterialPageRoute(
                            builder: (_) => OrderEditor(
                                customer: 'Demo',
                                currency: 'AFN',
                                employees: const [],
                                measurements: const [
                                  {
                                    'id': 'm',
                                    'garment': 'Perahan Tunban',
                                    'values': {'qad': 19},
                                    'unit': 'in'
                                  }
                                ],
                                onSave: (row) async {
                                  attempts.add(row);
                                  if (attempts.length == 1) throw Exception();
                                }))),
                    child: const Text('Open'))))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Total price'), '500');
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    for (int i = 0; i < 2; i++) {
      await tester.tap(find.widgetWithText(FilledButton, 'Create order'));
      await tester.pumpAndSettle();
    }
    expect(attempts.length, 2);
    expect(attempts.first, attempts.last);
    expect(attempts.last['m'], 'm');
    expect(find.text('Open'), findsOneWidget);
  });
}
