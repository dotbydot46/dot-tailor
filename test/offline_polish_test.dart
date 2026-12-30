import 'package:dot_tailor/main.dart';
import 'package:dot_tailor/order_editor.dart';
import 'package:dot_tailor/measurement_studio.dart';
import 'package:dot_tailor/localisation.dart';
import 'package:dot_tailor/garment_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'Duplicate adjusts original fitting and clears paid amount, colour and worker',
      (t) async {
    await t.binding.setSurfaceSize(const Size(1150, 940));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final old = <String, dynamic>{
      'id': 'old',
      'garment': 'Perahan Tunban',
      'unit': 'in',
      'values': {'qad': 39}
    };
    final source = <String, dynamic>{
      'number': 11,
      'snapshot': old,
      'colour': 'Blue',
      'quantity': 1,
      'price': 500,
      'employee_id': 'w',
      'advance': 200,
      'notes': const StyleNote('test', {'thread': 'double'}).encode()
    };
    OrderRow? result;
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Builder(
                builder: (ctx) => TextButton(
                    onPressed: () => Navigator.push(
                        ctx,
                        MaterialPageRoute(
                            builder: (_) => OrderEditor(
                                customer: 'Ali',
                                currency: 'AFN',
                                copyFrom: source,
                                localOrder: true,
                                employees: const [
                                  {'id': 'w', 'name': 'Worker'}
                                ],
                                measurements: [
                                  {
                                    ...old,
                                    'id': 'latest',
                                    'values': {'qad': 55}
                                  },
                                  old
                                ],
                                onMeasure: (g, u, n, v) async {
                                  expect(v['qad'], 39);
                                  expect(
                                      StyleNote.decode(n).preferences['thread'],
                                      'double');
                                  return {
                                    ...old,
                                    'id': 'fresh',
                                    'values': {'qad': 40},
                                    'notes': const StyleNote(
                                        '', {'thread': 'single'}).encode()
                                  };
                                },
                                onSave: (p) async {
                                  result = p;
                                }))),
                    child: const Text('Start'))))));
    Future<void> tap(String text) async {
      await t.tap(find.text(text).last);
      await t.pumpAndSettle();
    }

    await tap('Start');
    final colour = find.widgetWithText(TextFormField, 'Fabric colour');
    expect(t.widget<TextFormField>(colour).controller!.text, isEmpty);
    await t.enterText(colour, 'White');
    await tap('Adjust copied measurements');
    await tap('Next');
    await tap('Next');
    await t.tap(find.widgetWithText(FilledButton, 'Create order'));
    await t.pumpAndSettle();
    expect(result?['m'], 'fresh');
    expect(result?['colour'], 'White');
    expect(result?['a'], 0);
    expect(result?['e'], isNull);
    expect(StyleNote.decode(result!['n']).preferences['thread'], 'single');
    expect(old['values']['qad'], 39);
    expect(source['colour'], 'Blue');
  });

  test('Afghan mobile formats and local digits', () {
    for (final v in [
      '0771234567',
      '+93771234567',
      '۰۷۷۱۲۳۴۵۶۷',
      '+۹۳۷۷۱۲۳۴۵۶۷',
      '٠٧٧١٢٣٤٥٦٧'
    ]) {
      expect(validAfghanMobile(v), isTrue, reason: v);
    }
    for (final v in [
      '07',
      '07712345678',
      '0771234567س',
      '+930771234567',
      '0123456789',
      '+44771234567'
    ]) {
      expect(validAfghanMobile(v), isFalse, reason: v);
    }
    expect(translate('ps', 'Tailor'), 'خیاط');
  });
  test('New design values survive saving and printing', () async {
    for (final side in ['left', 'right']) {
      final options = {
        'pockets': side,
        'trouser_style': 'gibi',
        'trouser_pocket': 'yes',
        'thread': 'double'
      };
      final note = StyleNote('Test', options).encode();
      expect(StyleNote.decode(note).preferences, options);
      final html = await orderPrintHtml(
          order: {
            'number': 1,
            'notes': note,
            'quantity': 1,
            'garment': 'Perahan Tunban'
          },
          shopName: 'Shop',
          lang: 'ps',
          workerName: 'Ali',
          deadline: '',
          receipt: false,
          customer: 'Test',
          currency: 'AFN',
          paid: 0);
      for (final key in options.keys) {
        expect(
            html.contains(styleFields
                .firstWhere((f) => f.key == key)
                .choices[options[key]]![1]),
            isTrue,
            reason: key);
      }
    }
  });
  for (final size in [const Size(390, 740), const Size(1280, 760)]) {
    testWidgets('Guide remains visible while scrolling $size', (t) async {
      await t.binding.setSurfaceSize(size);
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(const MaterialApp(
          home: MeasurementStudio(
              customer: 'Ali',
              unit: 'in',
              garment: 'Perahan Tunban',
              notes: '',
              old: {})));
      await t.pumpAndSettle();
      final sleeve = find.byKey(const ValueKey('astin'));
      await t.ensureVisible(sleeve);
      await t.tap(sleeve);
      await t.pumpAndSettle();
      final guide = find.byKey(const ValueKey('guide-1'));
      final origin = t.getTopLeft(guide);
      await t.drag(find.byType(ListView).first, const Offset(0, -400));
      await t.pumpAndSettle();
      expect(t.getTopLeft(guide), origin);
      expect(t.getRect(guide).top, greaterThanOrEqualTo(0));
      expect(t.takeException(), isNull);
    });
  }
}
