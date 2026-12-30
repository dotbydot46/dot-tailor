import 'package:dot_tailor/main.dart';
import 'package:dot_tailor/garment_preferences.dart';
import 'package:dot_tailor/localisation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget page(String lang, List<RowData> records) => LanguageScope(
      language: lang,
      child: MaterialApp(
          theme: dotTheme(lang == 'fa' ? Brightness.dark : Brightness.light,
              rtl: lang != 'en'),
          home: Directionality(
              textDirection:
                  lang == 'en' ? TextDirection.ltr : TextDirection.rtl,
              child: CustomerRecords(
                  customer: const {'name': 'Test'},
                  records: records,
                  orders: const [
                    {
                      'number': 14,
                      'status': 'Ready',
                      'garment': 'Perahan Tunban'
                    }
                  ]))));
  final records = <RowData>[
    {
      'id': 'new',
      'garment': 'Perahan Tunban',
      'unit': 'in',
      'created_at': '2026-12-28T13:40:00Z',
      'values': {'qad': 23.5, 'sina': 33},
      'notes': const StyleNote(
          'Blue thread', {'hem': 'round', 'card_pattern': 'trouser'}).encode()
    },
    {
      'id': 'old',
      'garment': 'Perahan Tunban',
      'unit': 'cm',
      'created_at': '2026-12-28T10:00:00Z',
      'values': {'qad': 30.5},
      'notes': 'First fitting'
    }
  ];
  testWidgets(
      'each record keeps its own measurements, designs, units and instructions',
      (tester) async {
    final data = [
      {
        ...records.first,
        'notes': const StyleNote('Blue thread', {'hem': 'round'}).encode()
      },
      records.last
    ];
    await tester.pumpWidget(page('en', data));
    expect(find.text('23½'), findsOneWidget);
    expect(find.text('Blue thread'), findsOneWidget);
    expect(find.text('Rounded hem'), findsOneWidget);
    expect(find.text('30.5'), findsNothing);
    await tester.tap(find.text('#2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('#1'));
    await tester.pumpAndSettle();
    expect(find.text('30.5'), findsOneWidget);
    expect(find.text('First fitting'), findsOneWidget);
    expect(find.text('Blue thread'), findsNothing);
    await tester.tap(find.text('Orders  1'));
    await tester.pumpAndSettle();
    expect(find.text('#14'), findsOneWidget);
  });
  for (final lang in ['en', 'ps', 'fa']) {
    testWidgets(
        'wide $lang shows measurements alongside orders and keeps restricted actions hidden',
        (tester) async {
      await tester.binding.setSurfaceSize(Size(lang == 'ps' ? 980 : 1366, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(page(lang, records));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('profile-banner')), findsOneWidget);
      expect(find.text('#14'), findsOneWidget);
      expect(find.text('23½'), findsOneWidget);
      expect(find.text('Blue thread'), findsOneWidget);
      expect(find.text(translate(lang, 'New order')), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('owner can start an order for the displayed customer',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    String? result;
    await tester.pumpWidget(LanguageScope(
        language: 'en',
        child: MaterialApp(
            home: Builder(
                builder: (context) => TextButton(
                    onPressed: () async {
                      result = await Navigator.push<String>(
                          context,
                          MaterialPageRoute(
                              builder: (_) => CustomerRecords(
                                  customer: const {
                                    'name': 'Sample',
                                    'phone': '0700000000'
                                  },
                                  records: records,
                                  orders: const [],
                                  canOrder: true)));
                    },
                    child: const Text('Open'))))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New order'));
    await tester.pumpAndSettle();
    expect(result, 'order');
  });
  for (final lang in ['ps', 'fa']) {
    testWidgets('narrow $lang supports empty and populated history',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(page(lang, []));
      expect(find.text(translate(lang, 'No measurements')), findsOneWidget);
      await tester.pumpWidget(page(lang, records));
      await tester.pumpAndSettle();
      expect(find.text('23½'), findsOneWidget);
      expect(find.text(translate(lang, 'New measurements')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
