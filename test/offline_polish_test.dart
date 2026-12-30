import 'package:dot_tailor/main.dart';
import 'package:dot_tailor/measurement_studio.dart';
import 'package:dot_tailor/localisation.dart';
import 'package:dot_tailor/garment_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
