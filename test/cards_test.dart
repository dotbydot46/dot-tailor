import 'dart:io';
import 'dart:typed_data';
import 'package:dot_tailor/local_shop.dart';
import 'package:dot_tailor/shop_backup.dart';
import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:dot_tailor/main.dart';
import 'package:dot_tailor/order_editor.dart';
import 'package:dot_tailor/shop_lock.dart';
import 'package:dot_tailor/pieces.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory shopDir;
  late LocalShop shop;
  void openSampleShop() {
    shopDir = Directory.systemTemp.createTempSync('cards-');
    shop = LocalShop('${shopDir.path}/shop.sqlite');
    addTearDown(() {
      shop.close();
      shopDir.deleteSync(recursive: true);
    });
    shop.configure('Sample', 'Test', 'AFN', 'in');
    final c = shop.save('customers', {'full_name': 'Test customer'})['id'];
    final w = shop
        .save('employees', {'name': 'Worker A', 'role_name': 'Tailor'})['id'];
    final fit = shop.save('measurements', {
      'customer_id': c,
      'unit': 'in',
      'values': {'qad': 39}
    });
    final payload = <String, dynamic>{
      'm': fit['id'],
      'g': 'Shirt',
      'q': 2,
      'p': 800,
      'a': 200,
      'd': '2027-03-02',
      'e': w,
      'f': 'Customer',
      'colour': 'Green',
      'pieces': {
        '1': {
          'colour': 'Blue',
          'notes': 'Longer',
          'snapshot': {
            ...fit,
            'values': {'qad': 42}
          }
        }
      }
    };
    shop.createOrder('active', c, payload);
    shop.createOrder('done', c, {...payload, 'q': 1, 'pieces': {}});
    shop.change('done', 'complete');
    shop.change('done', 'deliver');
  }

  test(
      'garment variants survive recovery and removed cards stay in history only',
      () async {
    openSampleShop();
    RowData current() =>
        shop.list('orders').firstWhere((o) => o['id'] == 'active');
    final vault = ShopBackup.forTest(shop, Uint8List(32));
    final copy = await vault.save();
    final before = shop.snapshot();
    void correct(int q) {
      final job = shop.list('jobs').firstWhere((j) => j['id'] == 'active');
      shop.correct('active', correctionVersion(current(), job, 200), {
        'kind': 'edit',
        'price': 800,
        'quantity': q,
        'due_date': '2027-03-02'
      });
    }

    correct(1);
    correct(2);
    expect(pieceAt(current(), 1)['colour'], 'Green');
    expect(current()['corrections'].last['before']['pieces']['1']['colour'],
        'Blue');
    expect(shop.list('payments'), before['payments']);
    await vault.restore(await vault.read(copy));
    expect(shop.snapshot(), before);
    expect(pieceAt(current(), 1)['snapshot']['values']['qad'], 42);
    expect(pieceAt(current(), 0)['snapshot']['values']['qad'], 39);
  });
  testWidgets('worker tile opens ongoing and completed jobs', (t) async {
    openSampleShop();
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() async {
      debugDefaultTargetPlatformOverride = null;
      await t.binding.setSurfaceSize(null);
    });
    await t.binding.setSurfaceSize(const Size(1200, 800));
    await t.pumpWidget(MaterialApp(
        home: Workspace(
            local: shop,
            member: {
              'name': 'Test',
              'shop_id': 'local',
              'role': 'owner',
              'shops': shop.shop
            },
            onSwitch: () {})));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('desktop-nav-Team')));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, 'Unavailable');
    await t.pumpAndSettle();
    expect(find.text('No matching workers'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, 'worker a');
    await t.pumpAndSettle();
    await t.tap(find.text('Worker A').first);
    await t.pumpAndSettle();
    expect(find.text('Ongoing (1)'), findsOneWidget);
    expect(find.textContaining('#1  ·  Test customer'), findsOneWidget);
    expect(find.textContaining('Green  ·  Blue'), findsOneWidget);
    expect(find.text('Assigned'), findsOneWidget);
    await t.tap(find.text('Completed jobs (1)'));
    await t.pumpAndSettle();
    expect(find.textContaining('#2  ·  Test customer'), findsOneWidget);
    expect(find.text('Delivered'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
    await t.pumpAndSettle();
  });
  test('one receipt and three individual production cards', () async {
    final order = <String, dynamic>{
      'number': 13,
      'price': 1000,
      'quantity': 3,
      'colour': 'Green',
      'garment': 'Shirt',
      'snapshot': {
        'unit': 'in',
        'values': {'qad': 39}
      },
      'pieces': {
        '1': {
          'snapshot': {
            'unit': 'in',
            'values': {'qad': 42}
          },
          'colour': 'Blue',
          'notes': 'Longer'
        }
      }
    };
    expect(pieceAt(order, 1)['snapshot']['values']['qad'], 42);
    expect(pieceAt(order, 2)['snapshot']['values']['qad'], 39);
    final html = await orderPrintHtml(
        order: order,
        shopName: 'Shop',
        lang: 'en',
        workerName: 'Worker',
        deadline: '',
        receipt: false,
        both: true,
        customer: 'Buyer',
        currency: 'AFN',
        paid: 200);
    final cards = html.split('<article class="sheet">');
    expect(cards.length, 4);
    expect(cards.first, contains('800.00'));
    for (var i = 1; i <= 3; i++) {
      final title = cards[i].split('</header>').first.replaceAll('&#47;', '/');
      expect(title, contains('$i/3'));
      expect(cards[i], isNot(contains('Buyer')));
      expect(cards[i], isNot(contains('AFN')));
    }
    expect(cards.first, isNot(contains('Longer')));
    expect(cards[2], contains('42'));
    expect(cards[2], contains('Blue'));
    expect(cards[2], contains('Longer'));
    expect(cards[3], contains('Green'));
    expect(cards[3], isNot(contains('Longer')));
    expect(finishedJob({'status': 'Ready'}), isTrue);
    expect(finishedJob({'status': 'Assigned'}), isFalse);
  });
  testWidgets('quantity creates editable garment cards', (t) async {
    await t.binding.setSurfaceSize(const Size(1100, 920));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(MaterialApp(
        home: OrderEditor(
            customer: 'Ali',
            currency: 'AFN',
            localOrder: true,
            employees: const [],
            measurements: const [
          {
            'id': 'a',
            'garment': 'Shirt',
            'unit': 'in',
            'values': {'qad': 35}
          }
        ])));
    await t.tap(find.byTooltip('Increase quantity'));
    await t.pumpAndSettle();
    await t.tap(find.text('Card 2/2'));
    await t.pumpAndSettle();
    await t.enterText(
        find.widgetWithText(TextFormField, 'Fabric colour'), 'Indigo');
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.text('Indigo'), findsOneWidget);
    await t.tap(find.byTooltip('Decrease quantity'));
    await t.pumpAndSettle();
    expect(find.text('Indigo'), findsNothing);
    await t.tap(find.byTooltip('Increase quantity'));
    await t.pumpAndSettle();
    expect(find.text('Card 2/2'), findsOneWidget);
    expect(find.text('Indigo'), findsNothing);
  });
  testWidgets(
      'Type a quantity, edit separate colours, reset and page through cards',
      (t) async {
    await t.binding.setSurfaceSize(const Size(1050, 940));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(const MaterialApp(
        home: OrderEditor(
            customer: 'Sample',
            currency: 'AFN',
            localOrder: true,
            employees: [],
            measurements: [
          {
            'id': '1',
            'garment': 'Shirt',
            'unit': 'in',
            'values': {'qad': 39}
          }
        ])));
    final quantity = find.widgetWithText(TextFormField, 'Quantity');
    await t.enterText(quantity, '۳');
    await t.pumpAndSettle();
    Future<void> tap(String text) async {
      await t.tap(find.text(text).last);
      await t.pumpAndSettle();
    }

    for (final i in [1, 2, 3]) {
      expect(find.text('Card $i/3'), findsOneWidget);
    }
    for (final i in [1, 2]) {
      await tap('Card $i/3');
      await t.enterText(find.widgetWithText(TextFormField, 'Fabric colour'),
          i == 1 ? 'Green' : 'Red');
      await tap('Save');
    }
    expect(find.text('Green'), findsNWidgets(2));
    expect(find.text('Red'), findsOneWidget);
    await tap('Card 2/3');
    await tap('Use card 1 details');
    expect(find.text('Green'), findsNWidgets(3));
    await t.enterText(quantity, '8');
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Next cards'));
    await t.pumpAndSettle();
    expect(find.text('Card 8/8'), findsOneWidget);
    await t.enterText(quantity, '2');
    await t.pumpAndSettle();
    expect(find.text('Card 2/2'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  test('local lock persists and rejects wrong passwords', () async {
    final dir = Directory.systemTemp.createTempSync();
    addTearDown(() => dir.deleteSync(recursive: true));
    final lock = ShopLock(dir);
    await lock.set('example12345');
    expect(await ShopLock(dir).verify('example12345'), isTrue);
    expect(await lock.verify('wrong'), isFalse);
    await expectLater(lock.set('another12345'), throwsFormatException);
    lock.file.writeAsStringSync('invalid');
    expect(await lock.verify('example12345'), isFalse);
  }, timeout: const Timeout(Duration(minutes: 2)));
}
