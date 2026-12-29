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
}
