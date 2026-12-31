import 'package:dot_tailor/main.dart';
import 'package:dot_tailor/garment_preferences.dart';
import 'package:dot_tailor/measurement_studio.dart';
import 'package:dot_tailor/localisation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Both local languages have translated copy', () {
    for (final row in translations.entries) {
      expect(row.value, hasLength(2));
      for (final label in row.value) {
        expect(label.trim(), isNotEmpty, reason: row.key);
        // Product names stay in English in both right-to-left locales.
        final translated = label.replaceAll('Dot Tailor', '').replaceAll('Dot Academy', '');
        expect(translated, isNot(matches(RegExp('[a-zA-Z]'))), reason: row.key);
        for (final brand in ['Dot Tailor', 'Dot Academy']) {
          if (row.key.contains(brand) && row.key != 'Welcome to Dot Tailor') {
            expect(label, contains(brand), reason: row.key);
          }
        }
      }
      expect(row.value.last, isNot(matches(RegExp('[ټډړږښڅځڼېۍ]'))),
          reason: row.key);
    }
  });
  for (final lang in ['en', 'ps', 'fa']) {
    test('Localized printouts and legacy measurements $lang', () async {
      final order = <String, dynamic>{
        'id': 'o',
        'number': 273,
        'garment': 'Perahan Tunban',
        'employee_id': 'w',
        'quantity': 2,
        'price': 1500,
        'created_at': '2026-12-30',
        'due_date': '2027-01-04',
        'status': 'Assigned',
        'snapshot': {
          'unit': 'in',
          'values': {for (final f in tailorFields) f.first: 22.5}
        },
        'notes': StyleNote('Sample 123', {
          for (final f in styleFields)
            if (f.key != 'card_pattern') f.key: f.choices.keys.first
        }).encode()
      };
      for (final v in ['', '-sheet', '-receipt']) {
        final html = await orderPrintHtml(
            order: order,
            shopName: 'Dot Tailor',
            lang: lang,
            workerName: 'عمر',
            deadline: '2027-01-02',
            receipt: v == '-receipt',
            both: v.isEmpty,
            customer: 'Sharafat',
            currency: 'AFN',
            paid: 400);
        expect(html, contains(translate(lang, 'Perahan Tunban')));
        if (v == '-sheet') {
          expect(html, isNot(contains('Sharafat')));
          expect(html, isNot(contains('AFN')));
          expect(html, contains(measurementLabel(lang, 'qad')));
        }
      }
      final list = workListHtml(
          lang,
          'Dot Tailor',
          '2026-12-30',
          [
            {...order, 'employee_id': null}
          ],
          (o) => null,
          (o) => 'unused');
      expect(list, contains(translate(lang, 'Garment')));
      expect(list, contains(translate(lang, 'Unassigned')));
      expect(list, contains(translate(lang, 'Perahan Tunban')));
      if (lang != 'en') {
        expect(
            measurementLabel(lang, 'Neck'), measurementLabel(lang, 'yakhan'));
        expect(measurementLabel(lang, 'Sleeve length'),
            measurementLabel(lang, 'astin'));
        expect(measurementLabel(lang, 'Knee'), isNot('Knee'));
      }
    });
  }
}
