import 'dart:convert';
import 'package:dot_tailor/order_editor.dart' show OrderEditor;
import 'package:dot_tailor/main.dart';
import 'package:dot_tailor/garment_preferences.dart';
import 'package:dot_tailor/localisation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'customer_handoff_test.dart' show LocalJson;

void main() {
  final order = <String, dynamic>{
    'id': 'o',
    'simple': true,
    'status': 'New',
    'customer_id': 'c',
    'number': 27,
    'price': 950,
    'quantity': 2,
    'garment': 'Perahan Tunban',
    'due_date': orderDay(5),
    'snapshot': {
      'values': {'qad': 12.5},
      'unit': 'in'
    },
    'notes': const StyleNote('Check <length>', {'hem': 'round'}).encode()
  };
  final job = <String, dynamic>{
    'id': 'j',
    'stage': 'whole',
    'state': 'new',
    'due_date': orderDay(5)
  };
  testWidgets(
      'Returning customer can reuse a card or start fresh without overwriting it',
      (t) async {
    final saved = {
      'id': 'first',
      'unit': 'in',
      'garment': 'Perahan Tunban',
      'values': {'qad': 39},
      'notes': order['notes']
    };
    int attempts = 0;
    await t.binding.setSurfaceSize(const Size(1160, 860));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(LanguageScope(
        language: 'en',
        child: MaterialApp(
            home: OrderEditor(
                customer: 'Demo',
                currency: 'AFN',
                employees: const [],
                measurements: [saved],
                measurementCard: (r, l, v) => MeasurementRecordCard(
                    record: r, latest: l, version: v, expandOnOpen: true),
                onMeasure: (g, u, n, v) async {
                  expect(n, isEmpty);
                  expect(v, isEmpty);
                  if (++attempts == 1) return null;
                  return {
                    ...saved,
                    'id': 'second',
                    'values': {'qad': 42},
                    'notes': 'New style'
                  };
                }))));
    await t.pumpAndSettle();
    expect(find.text('39'), findsOneWidget);
    expect(find.text('Rounded hem'), findsWidgets);
    await t.tap(find.text('New measurements'));
    await t.pumpAndSettle();
    expect(find.text('39'), findsOneWidget);
    await t.tap(find.text('Use these measurements'));
    await t.pumpAndSettle();
    expect(find.text('Delivery and payment'), findsOneWidget);
    await t.tap(find.text('Back'));
    await t.pumpAndSettle();
    await t.tap(find.text('New measurements'));
    await t.pumpAndSettle();
    expect(find.text('42'), findsOneWidget);
    expect(saved['values'], {'qad': 39});
    expect(t.takeException(), isNull);
  });
  test('Receipts on older orders are grouped by payment date', () {
    final now = DateTime(2026, 12, 30, 12);
    final d = ShopReportData([
      {...order, 'created_at': '2026-10-02'}
    ], [
      for (final n in [100, 200])
        {'order_id': 'o', 'paid_at': now.toIso8601String(), 'amount': n},
      {'order_id': 'o', 'paid_at': '2026-10-02', 'amount': 650}
    ], 1, now);
    expect(d.placed, isEmpty);
    expect(d.periodPaid['o'], 300);
    expect(d.paid['o'], 950);
  });
  test('Shop without staff can finish a single job directly', () {
    final actions = shopActions(order,
        worker: false, owner: true, canAssign: false, unpaid: true);
    desktopControls(order, job, actions, true);
    expect(actions.keys,
        containsAll(['complete', 'both', 'receipt', 'sheet', 'pay']));
    expect(actions.keys, isNot(contains('cut')));
    expect(actions.keys, isNot(contains('assign')));
  });
  test('Separate worker date and collection date, no late flag after return',
      () {
    final j = {
      ...job,
      'employee_id': 'e',
      'state': 'assigned',
      'due_date': orderDay(-1)
    };
    expect(workerLate(order, j, dateNow()), isTrue);
    expect(workerLate({...order, 'status': 'Ready'}, j, dateNow()), isFalse);
    expect(
        desktopJobs([
          {
            'order_id': 'o',
            'jobs': [job, j]
          }
        ]),
        isEmpty);
    final controls = <String, String>{};
    desktopControls(order, job, controls, false);
    expect(controls.containsKey('receipt'), isFalse);
    expect(controls.containsKey('both'), isFalse);
  });
  test('Receipt excludes designs and work sheet excludes identity and pricing',
      () async {
    Future<String> html(bool receipt, {num amount = 200, bool both = false}) =>
        orderPrintHtml(
            order: order,
            shopName: 'Studio <A>',
            lang: 'en',
            workerName: 'Taylor',
            deadline: orderDay(2),
            receipt: receipt,
            both: both,
            customer: 'CustomerXYZ',
            currency: 'AFN',
            paid: amount);
    final receipt = await html(true);
    expect(receipt, contains('AFN 750.00'));
    expect(receipt, contains('CustomerXYZ'));
    expect(receipt, contains('size:A5 landscape'));
    final combined = await html(false, both: true);
    expect(combined, contains('size:A4 portrait'));
    expect(combined, contains('height:140.5mm'));
    final halves = combined.split('<article class="sheet">');
    expect(halves.length, 2);
    expect(halves.first, contains('CustomerXYZ'));
    expect(halves.first, isNot(contains('Check &lt;length&gt;')));
    expect(halves.last, contains('Check &lt;length&gt;'));
    expect(halves.last, isNot(contains('CustomerXYZ')));
    expect(halves.last, isNot(contains('AFN')));
    expect(halves.last, contains('12½'));
    expect(receipt, isNot(contains('Taylor')));
    expect(await html(true, amount: 950), contains('Paid in full'));
    expect(await html(true, amount: 1000), contains('Credit'));
    expect(receipt, isNot(contains('Check &lt;length&gt;')));
    final sheet = await html(false);
    expect(sheet, contains('size:A5 landscape'));
    expect(sheet, contains('Studio &lt;A&gt;'));
    expect(sheet, contains('Check &lt;length&gt;'));
    expect(sheet, contains('12½'));
    expect(sheet, contains('Selected designs'));
    expect(sheet, contains('Returned on'));
    expect(sheet, isNot(contains('<select')));
    expect(sheet, contains('data:image/png'));
    expect(sheet, isNot(contains('AFN')));
    expect(sheet, isNot(contains('CustomerXYZ')));
  });
  for (final lang in ['en', 'ps', 'fa']) {
    testWidgets('Windows $lang shop work desk and cutting handoff', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() {
        debugDefaultTargetPlatformOverride = null;
      });
      await t.binding.setSurfaceSize(Size(lang == 'fa' ? 940 : 1280, 800));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final current = {...job};
      final lateOrder = lang == 'ps';
      final client = SupabaseClient('https://example.invalid', 'test',
          isolate: LocalJson(), httpClient: MockClient((request) async {
        final endpoint = request.url.pathSegments.last;
        dynamic result = [];
        if (endpoint == 'shops')
          result = [
            {'name': 'Sample Studio', 'currency': 'AFN', 'unit': 'in'}
          ];
        if (endpoint == 'employees')
          result = [
            {'id': 'e', 'name': 'Test tailor', 'active': true}
          ];
        if (endpoint == 'customers')
          result = [
            {'id': 'c', 'full_name': 'Demo customer'}
          ];
        if (endpoint == 'payments')
          result = [
            {
              'order_id': 'o',
              'amount': 250,
              'paid_at': DateTime.now().toIso8601String()
            }
          ];
        if (endpoint == 'v03_orders')
          result = [
            {
              ...order,
              if (lateOrder) 'due_date': orderDay(-1),
              if (current['employee_id'] != null) ...{
                'employee_id': 'e',
                'status': 'Assigned'
              }
            }
          ];
        if (endpoint == 'order_items')
          result = [
            {
              'order_id': 'o',
              'jobs': [current]
            }
          ];
        if (endpoint == 'jobs') {
          expect(request.method, 'PATCH');
          expect(request.url.queryParameters['shop_id'], 'eq.s');
          current.addAll(jsonDecode(request.body));
          result = {'id': 'j'};
        }
        return http.Response(jsonEncode(result), 200,
            request: request, headers: {'content-type': 'application/json'});
      }));
      addTearDown(client.dispose);
      await t.pumpWidget(LanguageScope(
          language: lang,
          child: MaterialApp(
              theme: dotTheme(lang == 'fa' ? Brightness.dark : Brightness.light,
                  rtl: lang != 'en'),
              builder: (_, child) => Directionality(
                  textDirection:
                      lang == 'en' ? TextDirection.ltr : TextDirection.rtl,
                  child: child!),
              home: Workspace(member: const {
                'role': 'owner',
                'shop_id': 's',
                'shops': {'name': 'Sample Studio'}
              }, client: client, onSwitch: () {}))));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('desk-welcome')), findsOneWidget);
      final sidebar = find.byKey(const ValueKey('desktop-sidebar'));
      expect(sidebar, findsOneWidget);
      expect(t.getSize(sidebar).width, lang == 'fa' ? 66 : 224);
      final navHome = find.byKey(const ValueKey('desktop-nav-Home'));
      final navOrders = find.byKey(const ValueKey('desktop-nav-Orders'));
      expect(navHome, findsOneWidget);
      expect(navOrders, findsOneWidget);
      expect(find.text('${translate(lang, "Awaiting collection")}  0'),
          findsOneWidget);
      if (lateOrder) {
        await t.tap(find.text('${translate(lang, "Overdue")}  1'));
        await t.pumpAndSettle();
        expect(find.textContaining('Demo customer'), findsOneWidget);
      }
      await t.tap(navOrders);
      await t.pumpAndSettle();
      expect(find.text('AFN 950.00'), findsOneWidget);
      await t.tap(navHome);
      await t.pumpAndSettle();
      expect(find.textContaining('Demo customer'), findsOneWidget);
      await t.tap(find.textContaining('Demo customer'));
      await t.pumpAndSettle();
      await t.tap(find.text(translate(lang, 'Mark cutting complete')));
      await t.pumpAndSettle();
      expect(current['stage'], 'stitching');
      expect(find.text(translate(lang, 'Awaiting worker')), findsNWidgets(2));
      if (lang == 'en' || lateOrder) {
        final assign = translate(lang, 'Assign');
        await t.tap(find.textContaining('Demo customer'));
        await t.pumpAndSettle();
        await t.ensureVisible(find.text(assign));
        await t.tap(find.text(assign));
        await t.pumpAndSettle();
        await t.tap(find.byType(DropdownButtonFormField<String>));
        await t.pumpAndSettle();
        await t.tap(find.text('Test tailor').last);
        await t.pumpAndSettle();
        await t.tap(find.widgetWithText(FilledButton, assign));
        await t.pumpAndSettle();
        expect(current['employee_id'], 'e');
        expect(current['due_date'], orderDay(2));
        expect(find.text(orderDay(lateOrder ? -1 : 5)), findsOneWidget);
      }
      await t.tap(find.byKey(const ValueKey('desktop-nav-Reports')));
      await t.pumpAndSettle();
      expect(find.text(translate(lang, 'Orders completed')), findsOneWidget);
      expect(find.textContaining('Demo customer'), findsOneWidget);
      expect(find.text(translate(lang, 'Partially paid')), findsOneWidget);
      expect(find.text('AFN 700.00'), findsOneWidget);
      await t.tap(find.text(translate(lang, 'Today')));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.tap(navHome);
      await t.pumpAndSettle();
      await t.binding.setSurfaceSize(const Size(550, 800));
      await t.pumpAndSettle();
      expect(t.getSize(sidebar).width, 66);
      final board = find.byWidgetPredicate(
          (w) => w is ListView && w.key == const ValueKey(0));
      await t.scrollUntilVisible(find.textContaining('Demo customer'), 250,
          scrollable: find
              .descendant(of: board, matching: find.byType(Scrollable))
              .first);
      await t.pumpAndSettle();
      expect(find.textContaining('Demo customer'), findsOneWidget);
      expect(t.takeException(), isNull);
      debugDefaultTargetPlatformOverride = null;
    });
  }
}

String orderDay(int days) {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day + days)
      .toIso8601String()
      .split('T')
      .first;
}
