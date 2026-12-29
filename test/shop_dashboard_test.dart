import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dot_tailor/main.dart';
import 'package:dot_tailor/localisation.dart';

void main() {
  final today = DateTime.now();
  final orders = <RowData>[
    {
      'id': 1,
      'created_at': today.toIso8601String(),
      'price': 800,
      'quantity': 2,
      'status': 'Stitching',
      'due_date': dateNow()
    },
    {
      'id': 2,
      'created_at': today.subtract(const Duration(days: 15)).toIso8601String(),
      'price': 100,
      'quantity': 1,
      'status': 'Delivered'
    },
    {
      'id': 3,
      'created_at': today.toIso8601String(),
      'price': 150,
      'quantity': 1,
      'status': 'Cancelled'
    },
  ];
  final payments = <RowData>[
    {'order_id': 1, 'paid_at': today.toIso8601String(), 'amount': 200},
    {'order_id': 2, 'paid_at': today.toIso8601String(), 'amount': 100}
  ];
  test(
      'uses receipt dates for cash, order dates for value and remaining balance',
      () {
    final data = ShopReportData(orders, payments, 7, today);
    expect(data.received, 300);
    expect(data.value, 800);
    expect(data.owed, 600);
    expect(data.garments, 2);
    expect(data.bins, [0, 0, 0, 0, 0, 0, 2]);
    expect(data.statuses, {'In progress': 1, 'Cancelled': 1});
    expect(ShopReportData(orders, payments, 30, today).value, 900);
    expect(ShopReportData(orders, payments, 0, today).placed.length, 3);
  });
  test(
      'counts a late return once with original worker and tracks live deadlines',
      () {
    final n = DateTime(2026, 12, 29, 14);
    final data = attachReportHistory([
      {
        'id': 'a',
        'status': 'Delivered',
        'created_at': '2026-11-01',
        'employee_id': 'other'
      },
      {
        'id': 'b',
        'status': 'Assigned',
        'employee_id': 'x',
        'created_at': '2026-11-02'
      },
      {
        'id': 'c',
        'status': 'Ready',
        'employee_id': 'x',
        'created_at': '2026-12-29'
      }
    ], [
      {
        'order_id': 'a',
        'jobs': [
          {
            'state': 'approved',
            'job_history': [
              {
                'state': 'approved',
                'employee_id': 'x',
                'changed_at': '2026-12-29T09:00:00'
              },
              {
                'state': 'approved',
                'employee_id': 'y',
                'changed_at': '2026-12-20T09:00:00'
              }
            ]
          }
        ]
      },
      {
        'order_id': 'b',
        'jobs': [
          {'state': 'assigned', 'due_date': '2026-12-28'}
        ]
      }
    ]);
    final report = ShopReportData(data, [], 1, n);
    expect(report.completedBy, {'x': 1});
    expect(report.finished, 1);
    expect(report.undated, 1);
    expect(report.placed.length, 1);
    expect(report.assigned, {'x': 1});
    expect(report.late, {'x': 1});
    expect(ShopReportData(data, [], 0, n).finished, 2);
  });
  test('today, late, ready and closed orders are separated', () {
    expect(matchesWork(orders.first, 'Due today', dateNow()), isTrue);
    expect(
        matchesWork({'status': 'Ready', 'due_date': '2025-01-01'}, 'Overdue',
            dateNow()),
        isFalse);
    expect(
        matchesWork({'status': 'Delivered', 'due_date': dateNow()}, 'Due today',
            dateNow()),
        isFalse);
    expect(
        matchesWork({'status': 'Ready', 'contacted_at': 'yes'},
            'Awaiting collection', dateNow()),
        isTrue);
  });
  Widget app(String lang, Widget child) => LanguageScope(
      language: lang,
      child: MaterialApp(
          theme: dotTheme(lang == 'fa' ? Brightness.dark : Brightness.light,
              rtl: lang != 'en'),
          home: Directionality(
              textDirection:
                  lang == 'en' ? TextDirection.ltr : TextDirection.rtl,
              child: Scaffold(
                  body: SingleChildScrollView(
                      padding: const EdgeInsets.all(18), child: child)))));
  for (final lang in ['en', 'ps', 'fa']) {
    testWidgets('narrow $lang task shortcuts and interactive reports',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 760));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      String? filter;
      await tester.pumpWidget(app(
          lang,
          ShopHome(
              name: 'Demo',
              orders: orders,
              onFilter: (v) => filter = v,
              onCustomer: () {},
              onOrder: () {},
              onEmployee: () {})));
      await tester.pumpAndSettle();
      await tester.tap(find.text(translate(lang, 'Due today')));
      expect(filter, 'Due today');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(app(lang,
          ShopReports(orders: orders, payments: payments, currency: 'AFN')));
      await tester.pumpAndSettle();
      expect(find.text('AFN 800.00'), findsOneWidget);
      await tester.tap(find.text(translate(lang, 'Last 30 days')));
      await tester.pumpAndSettle();
      expect(find.text('AFN 900.00'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(app(
          lang, ShopReports(orders: orders, payments: null, currency: 'AFN')));
      await tester.pumpAndSettle();
      expect(find.textContaining('AFN'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
