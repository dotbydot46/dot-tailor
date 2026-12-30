import 'dart:io';
import 'package:dot_tailor/local_shop.dart';
import 'package:dot_tailor/main.dart';
import 'package:dot_tailor/localisation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
      'Customer totals include older delivered orders, exclude cancelled and keep actual receipts',
      () {
    final orders = <RowData>[
      for (final id in ['a', 'b', 'c', 'd', 'e'])
        {
          'id': id,
          'customer_id': 'c',
          'price': id == 'e' ? 0 : 100,
          'status': id == 'c' ? 'Cancelled' : 'Delivered'
        }
    ];
    final book = PaymentBook(
        orders,
        [
          {
            'order_id': 'a',
            'amount': 0.1,
            'paid_at': '2026-01-03',
            'method': 'cash'
          },
          {
            'order_id': 'a',
            'amount': 0.2,
            'paid_at': '2026-01-03',
            'method': 'cash'
          },
          {
            'order_id': 'c',
            'amount': 50,
            'paid_at': '2026-01-03',
            'method': 'transfer'
          },
          {
            'order_id': 'd',
            'amount': 100,
            'paid_at': '2026-01-01',
            'method': 'cash'
          }
        ],
        '2026-01-03');
    expect(book.today, {'Cash': 30, 'Transfer': 5000});
    expect(book.outstanding, {'c': 19970});
    expect(orders.map(book.status),
        ['Partially paid', 'Unpaid', 'Cancelled', 'Paid in full', 'No charge']);
    expect(orders.where((o) => book.matches(o, 'Outstanding balance')),
        hasLength(2));
  });
  for (final lang in ['ps', 'fa']) {
    testWidgets('Narrow $lang balance and transfer entry', (t) async {
      await t.binding.setSurfaceSize(const Size(375, 760));
      addTearDown(() => t.binding.setSurfaceSize(null));
      RowData? result;
      await t.pumpWidget(LanguageScope(
          language: lang,
          child: MaterialApp(
              builder: (_, child) => Directionality(
                  textDirection: TextDirection.rtl, child: child!),
              home: Builder(
                  builder: (ctx) => Scaffold(
                      body: TextButton(
                          onPressed: () async {
                            result = await showDialog<RowData>(
                                context: ctx,
                                builder: (_) => const PaymentDialog(
                                    name: 'Sami',
                                    number: '12',
                                    currency: 'AFN',
                                    balance: 3025,
                                    entries: []));
                          },
                          child: const Text('Open')))))));
      await t.tap(find.text('Open'));
      await t.pumpAndSettle();
      await t.tap(find.text(translate(lang, 'Full balance')));
      await t.pumpAndSettle();
      await t.tap(find.text(translate(lang, 'Transfer')));
      await t.pumpAndSettle();
      await t.tap(find.byType(FilledButton));
      await t.pumpAndSettle();
      expect(result, {'cents': 3025, 'method': 'Transfer'});
      expect(t.takeException(), isNull);
    });
  }
  late LocalShop db;
  late Directory dir;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('dt84');
    db = LocalShop('${dir.path}/shop.sqlite');
    db.configure('Sample', 'Owner', 'AFN', 'in');
    final c = db
        .save('customers', {'full_name': 'Sami', 'phone': '0770000000'})['id'];
    final m = db.save('measurements', {
      'customer_id': c,
      'unit': 'in',
      'values': {'qad': 32}
    })['id'];
    db.createOrder('o', c, {
      'g': 'Perahan Tunban',
      'p': 800,
      'a': 200,
      'f': 'Shop',
      'n': '',
      'q': 1,
      'm': m,
      'd': '2027-02-10'
    });
  });
  tearDown(() {
    db.close();
    dir.deleteSync(recursive: true);
  });
  test('Repeat token and stale payment cannot charge a second time', () {
    db.payment('x', 'o', 25, 'Cash', expectedCents: 60000);
    db.payment('x', 'o', 25, 'Cash', expectedCents: 60000);
    expect(() => db.payment('y', 'o', 25, 'Cash', expectedCents: 60000),
        throwsStateError);
    expect(() => db.payment('z', 'o', 0.001, 'Cash'), throwsStateError);
    expect(db.list('payments'), hasLength(2));
  });
  testWidgets(
      'Reports to customer history to partial payment and refreshed balance',
      (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() async {
      debugDefaultTargetPlatformOverride = null;
      await t.binding.setSurfaceSize(null);
    });
    await t.binding.setSurfaceSize(const Size(1200, 900));
    await t.pumpWidget(LanguageScope(
        language: 'en',
        child: MaterialApp(
            home: Workspace(
                member: const {'role': 'owner', 'shop_id': 'local'},
                local: db,
                onSwitch: () {}))));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('desktop-nav-Reports')));
    await t.pumpAndSettle();
    final owed = find.textContaining('Outstanding balances');
    await t.ensureVisible(owed);
    await t.tap(owed);
    await t.pumpAndSettle();
    await t.tap(find.text('Sami').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Record payment').last);
    await t.pumpAndSettle();
    final field = find.descendant(
        of: find.byType(PaymentDialog), matching: find.byType(TextField));
    await t.enterText(field, '601');
    await t.pumpAndSettle();
    expect(
        t
            .widget<FilledButton>(find.descendant(
                of: find.byType(PaymentDialog),
                matching: find.byType(FilledButton)))
            .onPressed,
        isNull);
    await t.enterText(field, '۲۰۰');
    await t.pumpAndSettle();
    expect(find.byType(CheckboxListTile), findsOneWidget);
    await t.tap(find.byType(CheckboxListTile));
    await t.pumpAndSettle();
    await t.tap(find.textContaining('Confirm payment'));
    await t.pumpAndSettle();
    expect(db.list('payments').length, 2);
    expect(find.textContaining('Outstanding balances · All time  AFN 400.00'),
        findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
