import 'package:dot_tailor/main.dart';
import 'package:dot_tailor/measurement_studio.dart';
import 'package:dot_tailor/localisation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final o = <String, dynamic>{
    'status': 'New',
    'simple': true,
    'number': 14,
    'quantity': 1,
    'price': 850,
    'due_date': '2027-01-08',
    'snapshot': {
      'values': {'qad': 24},
      'unit': 'in'
    },
    'garment': 'Perahan Tunban'
  };
  test('Only owners may correct open orders', () {
    for (final status in ['New', 'Ready', 'Delivered', 'Cancelled']) {
      for (final owner in [true, false]) {
        final a = <String, String>{};
        desktopControls({...o, 'status': status}, {'state': 'new'}, a, owner);
        expect(a.containsKey('editOrder'), owner && status == 'New');
        expect(a.containsKey('cancelOrder'), owner && status == 'New');
        expect(a.containsKey('history'), owner);
      }
    }
  });
  for (final lang in ['en', 'ps', 'fa']) {
    testWidgets('Advanced group layout and preserved values $lang', (t) async {
      await t.binding.setSurfaceSize(Size(
          lang == 'en'
              ? 1160
              : lang == 'ps'
                  ? 860
                  : 360,
          850));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(LanguageScope(
          language: lang,
          child: MaterialApp(
              home: Directionality(
                  textDirection:
                      lang == 'en' ? TextDirection.ltr : TextDirection.rtl,
                  child: const MeasurementStudio(
                      customer: 'Demo',
                      unit: 'in',
                      garment: 'Perahan Tunban',
                      notes: '',
                      old: {'ran': 18})))));
      await t.pumpAndSettle();
      final toggle = find.text(translate(lang, 'Advanced measurements'));
      await t.scrollUntilVisible(toggle, 200,
          scrollable: find.byType(Scrollable).first);
      await t.tap(toggle);
      await t.pumpAndSettle();
      final thigh = find.byKey(const ValueKey('ran'));
      await t.scrollUntilVisible(thigh, 180,
          scrollable: find.byType(Scrollable).first);
      expect(t.widget<TextFormField>(thigh).controller!.text, '18');
      for (final i in [5, 6, 7, 8, 10, 11, 14, 15, 16]) {
        expect(find.byKey(ValueKey(tailorFields[i][0])), findsOneWidget);
      }
      if (lang == 'en')
        expect(t.getTopLeft(find.byKey(const ValueKey('kamar'))).dy,
            t.getTopLeft(find.byKey(const ValueKey('baghal'))).dy);
      expect(t.takeException(), isNull);
    });
  }
  for (final cancel in [true, false]) {
    testWidgets('Validate corrections cancel=$cancel', (t) async {
      await t.pumpWidget(LanguageScope(
          language: 'en',
          child: MaterialApp(
              home: CorrectionDialog(
                  order: o,
                  customer: 'Demo',
                  job: const {},
                  paid: 200,
                  currency: 'AFN',
                  unit: 'in',
                  cancel: cancel))));
      if (!cancel) await t.enterText(find.byType(TextField).last, '100');
      await t.tap(find.byType(FilledButton));
      await t.pumpAndSettle();
      expect(
          find.text(cancel
              ? 'Required'
              : 'Price cannot be lower than payments received.'),
          findsOneWidget);
    });
  }
}
