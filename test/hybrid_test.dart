import 'dart:io';
import 'dart:typed_data';
import 'package:dot_tailor/shop_backup.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dot_tailor/local_shop.dart';
import 'package:dot_tailor/main.dart';
import 'package:dot_tailor/localisation.dart';
import 'package:flutter/material.dart';

void main() {
  late Directory dir;
  late LocalShop db;
  LocalShop open() =>
      LocalShop('${dir.path}/cache.sqlite', cloud: 's', account: 'a');
  RecordMap sample() => {
        'shop': [
          {
            'id': 'local',
            'cloud': 's',
            'account': 'a',
            'operator': 'Owner',
            'name': 'Shop',
            'currency': 'AFN',
            'unit': 'in'
          }
        ],
        'customers': [
          {'id': 'c', 'full_name': 'Demo', 'phone': '0123', 'notes': ''}
        ],
        'employees': [
          {'id': 'w', 'name': 'Worker', 'active': true}
        ],
        'measurements': [
          {
            'id': 'm',
            'customer_id': 'c',
            'values': {'qad': 38},
            'unit': 'in',
            'garment': 'Perahan Tunban'
          }
        ],
        'orders': [
          {
            'id': 'o',
            'number': 24,
            'customer_id': 'c',
            'price': 500,
            'quantity': 1,
            'simple': true,
            'garment': 'Perahan Tunban',
            'status': 'New',
            'due_date': '2027-01-05'
          }
        ],
        'items': [
          {
            'order_id': 'o',
            'jobs': [
              {
                'id': 'j',
                'stage': 'whole',
                'state': 'new',
                'due_date': '2027-01-05'
              }
            ]
          }
        ],
        'payments': []
      };
  setUp(() {
    dir = Directory.systemTemp.createTempSync('hybrid');
    db = open();
  });
  tearDown(() {
    db.close();
    dir.deleteSync(recursive: true);
  });
  test('download, restart offline and keep payment and operation IDs on retry',
      () async {
    await db.exchange((_) async => sample());
    db.close();
    db = open();
    expect(db.measurements('c').single['values']['qad'], 38);
    db.change('o', 'cut');
    db.change('o', 'assign',
        {'employee_id': 'w', 'due_date': '2027-01-01', 'state': 'assigned'});
    db.payment('p', 'o', 200, 'Cash');
    final batch = db.pending;
    expect(batch.map((e) => e['kind']), ['cut', 'assign', 'pay']);
    expect(batch.last['data']['balance'], 500);
    await expectLater(
        db.exchange((_) async => throw const SocketException('offline')),
        throwsA(isA<SocketException>()));
    db.close();
    db = open();
    expect(db.pending, batch);
    expect(db.list('payments').single['amount'], 200);
    final response = sample();
    response['payments'] = [
      {'id': 'p', 'order_id': 'o', 'amount': 200}
    ];
    response['orders']
        .single
        .addAll({'status': 'Assigned', 'employee_id': 'w'});
    response['items'].single['jobs'].single.addAll(
        {'stage': 'stitching', 'state': 'assigned', 'employee_id': 'w'});
    await db.exchange((args) async {
      expect(args['edits'], batch);
      return response;
    });
    expect(db.pending, isEmpty);
    expect(db.list('payments').length, 1);
  });
  test(
      'wrong account, missing jobs, conflicting writes and in-flight edits preserve local state',
      () async {
    await db.exchange((_) async => sample());
    final original = db.snapshot();
    final other = sample();
    other['shop'].single['account'] = 'b';
    await expectLater(db.exchange((_) async => other), throwsStateError);
    await expectLater(
        db.exchange((_) async => sample()..['items'] = []), throwsA(anything));
    expect(db.snapshot(), original);
    expect(
        await db.exchange((_) async {
          db.save('customers', {'full_name': 'Local'}, 'c');
          return sample();
        }),
        false);
    await expectLater(db.exchange((_) async => throw StateError('conflict')),
        throwsStateError);
    expect(db.pending.single['before']['full_name'], 'Demo');
    expect(db.list('customers').single['full_name'], 'Local');
    expect(() => db.replaceFromSnapshot(original), throwsStateError);
  });
  test(
      'partial cloud results cannot erase an offline payment or clear its retry token',
      () async {
    await db.exchange((_) async => sample());
    db.payment('p', 'o', 125, 'Cash');
    final before = db.snapshot(), queue = db.pending;
    await expectLater(
        db.exchange((_) async => sample()), throwsA(isA<IncompleteSync>()));
    expect(db.snapshot(), before);
    expect(db.pending, queue);
    final vault = ShopBackup.forTest(db, Uint8List(32));
    final envelope = await vault.verify(await vault.save());
    expect(envelope['pendingCount'], 1);
    await expectLater(vault.restore(envelope), throwsStateError);
    final copy = LocalShop('${dir.path}/independent.sqlite');
    try {
      await ShopBackup.forTest(copy, Uint8List(32)).restore(envelope);
      expect(copy.list('payments').single['amount'], 125);
      expect(copy.shop!.containsKey('cloud'), isFalse);
      expect(copy.shop!.containsKey('account'), isFalse);
      expect(copy.pending, isEmpty);
      expect(db.pending, queue);
    } finally {
      copy.close();
    }
  });
  test('empty response cannot silently replace an existing shop', () async {
    await db.exchange((_) async => sample());
    final empty = sample();
    for (final key in [
      'customers',
      'employees',
      'orders',
      'measurements',
      'items'
    ]) {
      empty[key] = [];
    }
    await expectLater(
        db.exchange((_) async => empty), throwsA(isA<IncompleteSync>()));
    expect(db.list('orders').single['id'], 'o');
  });
  test('temporary reference and advance are saved together', () async {
    await db.exchange((_) async => sample());
    db.createOrder('aaaaaaaa-0000', 'c',
        {'q': 1, 'a': 80, 'p': 100, 'm': 'm', 'd': '2027-01-06'});
    expect(db.pending.single['kind'], 'order');
    expect(db.list('orders').first['number'], 'L-AAAAAAAA');
    expect(db.list('payments').length, 1);
    expect(() => db.payment('more', 'aaaaaaaa-0000', 21, 'Cash'),
        throwsStateError);
    expect(db.pending.length, 1);
    LocalShop.validate(db.snapshot());
  });
  testWidgets('cached shop shows existing customers and orders offline',
      (t) async {
    await db.exchange((_) async => sample());
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    try {
      await t.binding.setSurfaceSize(const Size(1200, 800));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(LanguageScope(
          language: 'en',
          child: MaterialApp(
              home: Workspace(
                  local: db,
                  member: const {
                    'shop_id': 's',
                    'role': 'owner',
                    'name': 'Owner',
                    'shops': {'name': 'Shop'}
                  },
                  onSwitch: () {}))));
      await t.pumpAndSettle();
      expect(find.textContaining('Demo'), findsWidgets);
      expect(t.takeException(), isNull);
      expect(find.text('Pending sync'), findsOneWidget);
      if (Platform.isWindows) {
        // The startup backup runs in an isolate outside the widget clock.
        // Wait for the verified file before teardown removes its directory.
        await t.runAsync(() async {
          final backup = ShopBackup(db);
          final timer = Stopwatch()..start();
          while (backup.files.isEmpty && timer.elapsed < const Duration(seconds: 15)) {
            await Future<void>.delayed(const Duration(milliseconds: 50));
          }
          expect(backup.files, isNotEmpty);
        });
        await t.pump();
      }
      await t.pumpWidget(const SizedBox());
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
