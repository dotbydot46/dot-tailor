import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dot_tailor/main.dart';
import 'package:dot_tailor/measurement_studio.dart';
import 'package:dot_tailor/localisation.dart';

void main() {
  test('Counts once per finished order by assignee within the completion period',
      () {
    final today = DateTime(2026, 12, 29);
    Map<String, dynamic> job(String status,
            {int age = 0, int? employee = 1, bool simple = true}) =>
        {
          'status': status,
          'employee_id': employee,
          'quantity': 4,
          'simple': simple,
          'created_at': today.subtract(const Duration(days: 25)).toIso8601String(),
          'completed_at': today.subtract(Duration(days: age)).toIso8601String()
        };
    final jobs = [
      job('Ready'),
      {...job('Ready', employee: 2), 'contacted_at': 'yes'},
      job('Delivered'),
      job('Cancelled'),
      job('Assigned'),
      job('Ready', simple: false),
      job('Ready', employee: null),
      job('Delivered', age: 7)
    ];
    final report = ShopReportData(jobs, [], 7, today);
    expect(report.completedBy, {1: 2, 2: 1});
    expect(report.unassigned, 1);
    expect(report.shared, 1);
    expect(ShopReportData(jobs, [], 0, today).completedBy, {1: 3, 2: 1});
  });

  testWidgets(
      'Pashto measurement guide changes for trousers and counts valid values',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(LanguageScope(
        language: 'ps',
        child: MaterialApp(
            home: Directionality(
                textDirection: TextDirection.rtl,
                child: MeasurementStudio(
                    customer: 'Demo',
                    unit: 'cm',
                    garment: 'Perahan Tunban',
                    notes: '',
                    old: {})))));
    final field = find.byKey(const ValueKey('partoog_qad'));
    await tester.ensureVisible(field);
    await tester.enterText(field, '۳۲½');
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, 650));
    await tester.pumpAndSettle();
    expect(find.text('1 / 8'), findsOneWidget);
    expect(find.text(measurementHelp('ps', 12)), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
