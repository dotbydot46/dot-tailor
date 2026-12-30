import 'package:dot_tailor/main.dart';
import 'package:dot_tailor/localisation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final lang in ['en', 'ps', 'fa']) {
    testWidgets('saved order supports both prints on one page $lang',
        (t) async {
      final calls = <String>[];
      await t.binding.setSurfaceSize(const Size(1150, 740));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(LanguageScope(
          language: lang,
          child: MaterialApp(
              home: Directionality(
                  textDirection:
                      lang == 'en' ? TextDirection.ltr : TextDirection.rtl,
                  child: ProductionCard(
                      order: const {
                        'number': 12,
                        'garment': 'Perahan Tunban',
                        'quantity': 1,
                        'due_date': '2027-01-10',
                        'employee_id': 'e',
                        'status': 'Assigned',
                        'simple': true,
                        'snapshot': {
                          'unit': 'in',
                          'values': {'qad': 42, 'astin': 12.5}
                        }
                      },
                      job: const {'employee_id': 'e', 'due_date': '2027-01-07'},
                      customer: 'Demo',
                      employee: 'Ali',
                      total: 'AFN 800',
                      balance: 'AFN 400',
                      actions: const {
                        'receipt': 'Print receipt',
                        'sheet': 'Print production card'
                      },
                      printSaved: (action) async {
                        calls.add(action);
                      })))));
      expect(find.text('2027-01-07'), findsOneWidget);
      expect(find.text('2027-01-10'), findsOneWidget);
      for (final key in [
        'Print both',
        'Print receipt',
        'Print production card'
      ]) {
        await t.tap(find.text(translate(lang, key)));
        await t.pumpAndSettle();
      }
      expect(calls, ['both', 'receipt', 'sheet']);
      expect(t.takeException(), isNull);
      await t.binding.setSurfaceSize(const Size(360, 720));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  }
}
