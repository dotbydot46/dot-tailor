import 'dart:io';
import 'package:dot_tailor/local_shop.dart';
import 'package:dot_tailor/main.dart';
import 'package:dot_tailor/localisation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;
  late LocalShop db;
  late String path;
  late String customer, worker;
  late RecordMap payload;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('tailor');
    path = '${dir.path}/shop.sqlite';
    db = LocalShop(path);
    db.configure("Ali's shop", 'Ali', 'AFN', 'in');
    customer = db.save(
        'customers', {'full_name': "O'Neil", 'phone': '0123456789'})['id'];
    worker = db.save('employees', {'name': 'Ahmad'})['id'];
    final m = db.save('measurements', {
      'customer_id': customer,
      'values': {'Chest': 32},
      'unit': 'in'
    });
    payload = {
      'g': 'Perahan Tunban',
      'm': m['id'],
      'q': 2,
      'd': '2027-01-03',
      'p': 800,
      'a': 200,
      'n': 'تور',
      'f': 'Customer'
    };
    db.createOrder('one', customer, payload);
  });
  tearDown(() {
    db.close();
    dir.deleteSync(recursive: true);
  });
  test('missing or empty fitting cannot create an order or advance', () {
    final empty = db.save('measurements', {
      'customer_id': customer,
      'values': {'qad': 0}
    });
    for (final id in [null, 'missing', empty['id']]) {
      expect(() => db.createOrder('bad', customer, {...payload, 'm': id}),
          throwsStateError);
    }
    expect(db.list('orders'), hasLength(1));
    expect(db.list('payments'), hasLength(1));
  });
  test('atomic corrections keep measurements, payments and history', () {
    RecordMap current() => correctionVersion(
        db.list('orders').single, db.list('jobs').single, 200);
    final prior = current();
    final patch = {
      'kind': 'edit',
      'price': 920,
      'quantity': 3,
      'due_date': '2027-01-06',
      'fit': {
        'unit': 'in',
        'values': {'Chest': 35},
        'notes': 'new'
      }
    };
    expect(() => db.correct('one', prior, {...patch, 'price': 100}),
        throwsStateError);
    db.correct('one', prior, patch);
    expect(() => db.correct('one', prior, patch), throwsStateError);
    expect(db.measurements(customer).length, 2);
    expect(db.measurements(customer).last['values']['Chest'], 32);
    expect(current()['snapshot']['values']['Chest'], 35);
    expect(current()['price'], 920);
    db.change('one', 'assign',
        {'employee_id': worker, 'due_date': '2027-01-04', 'state': 'assigned'});
    final other = db.save('employees', {'name': 'Other'});
    db.correct('one', current(), {
      'kind': 'reassign',
      'employee_id': other['id'],
      'worker_due': '2027-01-03'
    });
    expect(current()['employee_id'], other['id']);
    expect(
        () => db.correct('one', current(), {'kind': 'cancel', 'reason': ' '}),
        throwsStateError);
    db.correct('one', current(), {'kind': 'cancel', 'reason': 'Duplicate'});
    expect(() => db.payment('extra', 'one', 10, 'Cash'), throwsStateError);
    expect(() => db.correct('one', current(), patch), throwsStateError);
    expect(db.list('payments').single['amount'], 200);
    final order = db.list('orders').single;
    expect(order['status'], 'Cancelled');
    expect(order['corrections'].length, 3);
    expect(order['corrections'].first['reason'], 'Duplicate');
    LocalShop.validate(db.snapshot());
  });
  test('local restart retains the full job, credit and payments', () {
    db.createOrder('one', customer, payload);
    db.change('one', 'cut');
    expect(deskStage(db.list('orders').single, db.list('jobs').single),
        'Awaiting worker');
    db.change('one', 'assign',
        {'employee_id': worker, 'due_date': '2027-01-01', 'state': 'assigned'});
    db.close();
    db = LocalShop(path);
    expect(db.shop!['name'], "Ali's shop");
    expect(db.measurements(customer).length, 1);
    expect(db.list('orders').single['snapshot']['values']['Chest'], 32);
    expect(db.list('orders').single['notes'], 'تور');
    db.change('one', 'complete');
    db.change('one', 'contact');
    db.payment('pay', 'one', 600, 'Cash');
    db.payment('pay', 'one', 600, 'Cash');
    expect(() => db.payment('extra', 'one', 1, 'Cash'), throwsStateError);
    db.change('one', 'deliver');
    db.close();
    db = LocalShop(path);
    final order = attachReportHistory(db.list('orders'), db.items).single;
    expect(order['credited_to'], worker);
    expect(order['completed_at'], isNotNull);
    expect(order['status'], 'Delivered');
    expect(order['contacted_at'], isNotNull);
    expect(db.list('payments').length, 2);
  });
  test('exclusive shop, rollback and sequential numbering', () {
    expect(() => LocalShop(path), throwsStateError);
    expect(() => db.createOrder('two', customer, {...payload, 'a': 801}),
        throwsStateError);
    expect(db.items.length, 1);
    db.createOrder('three', customer, {...payload, 'e': worker});
    expect(db.list('orders').first['number'], 2);
    expect(db.items.length, 2);
  });
  testWidgets('desktop opens a local shop without Supabase', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    try {
      await t.binding.setSurfaceSize(const Size(1200, 800));
      db.close();
      await t.pumpWidget(LanguageScope(
          language: 'en',
          child:
              MaterialApp(home: Scaffold(body: LocalEntry(directory: dir)))));
      await t.tap(find.text('Open local shop'));
      await t.pumpAndSettle();
      expect(find.text('This PC only'), findsOneWidget);
      expect(find.textContaining("O'Neil"), findsWidgets);
      await t.tap(find.byKey(const ValueKey('desktop-nav-Reports')));
      await t.pumpAndSettle();
      expect(find.text('Orders completed'), findsOneWidget);
      await t.tap(find.byType(PopupMenuButton<String>).first);
      await t.pumpAndSettle();
      await t.tap(find.text('Switch shop').last);
      await t.pumpAndSettle();
      expect(find.text('Open local shop'), findsOneWidget);
      db = LocalShop(path);
      expect(db.list('orders').length, 1);
      expect(t.takeException(), isNull);
    } finally {
      debugDefaultTargetPlatformOverride = null;
      await t.binding.setSurfaceSize(null);
    }
  });
  test('private projection and durable retry after lost reply', () async {
    final calls = <RowData>[];
    final first = MonitorSync(db, (a) async {
      calls.add(a);
      throw const SocketException('offline');
    });
    expect(await first.run('u'), 'This PC only');
    first.enable('u');
    expect(await first.run('other'), 'Sign in to sync');
    expect(calls, isEmpty);
    expect(await first.run('u'), 'Pending sync');
    final record = calls.single['p_data']['orders'].single as Map;
    expect(
        record.keys,
        unorderedEquals([
          'customer',
          'number',
          'worker',
          'garment',
          'quantity',
          'stage',
          'due',
          'workerDue'
        ]));
    db.close();
    db = LocalShop(path);
    db.change('one', 'cut');
    final retry = MonitorSync(db, (a) async {
      calls.add(a);
      return true;
    });
    expect(await retry.run('u'), 'Synced');
    expect(calls[0], calls[1]);
    expect(calls.last['p_previous'], calls.first['p_revision']);
    expect(calls.last['p_data']['orders'].single['stage'], 'Awaiting worker');
    await retry.run('u');
    expect(calls.length, 3);
    db.change('one', 'complete');
    db.change('one', 'deliver');
    await retry.run('u');
    expect(calls.last['p_data']['orders'], isEmpty);
    retry.stop();
    expect(await retry.run('u'), 'This PC only');
    expect(calls.last['p_data'], isNull);
  });
  test('conflict does not overwrite another revision or change local data',
      () async {
    final sync = MonitorSync(db, (a) async => false);
    sync.enable('me');
    expect(await sync.run('me'), 'Sync conflict');
    expect(sync.link!['revision'], isNull);
    expect(db.list('orders').single['status'], 'New');
  });
  for (final lang in ['en', 'ps', 'fa']) {
    testWidgets('read only mobile panel $lang', (t) async {
      await t.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => t.binding.setSurfaceSize(null));
      db.change('one', 'assign', {
        'employee_id': worker,
        'due_date': '2020-01-01',
        'state': 'assigned'
      });
      await t.pumpWidget(LanguageScope(
          language: lang,
          child: MaterialApp(
              home: Directionality(
                  textDirection:
                      lang == 'en' ? TextDirection.ltr : TextDirection.rtl,
                  child: Scaffold(
                      body: ListView(children: [
                    MonitorPanel(monitorSnapshot(db), '2026-12-30T13:12:00Z')
                  ]))))));
      expect(find.textContaining("O'Neil"), findsOneWidget);
      expect(find.textContaining('Ahmad'), findsOneWidget);
      expect(find.text(translate(lang, 'Overdue')), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
