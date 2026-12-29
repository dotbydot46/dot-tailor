import 'dart:convert';
import 'package:dot_tailor/main.dart';
import 'package:dot_tailor/measurement_studio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:yet_another_json_isolate/yet_another_json_isolate.dart';

class LocalJson extends YAJsonIsolate {
  @override
  Future<dynamic> decode(String json) async => jsonDecode(json);
  @override
  Future<String> encode(Object? json) async => jsonEncode(json);
}

void main() {
  for (final source in ['Home', 'Customers', 'New order']) {
    testWidgets('new customer from $source opens measurements for returned ID',
        (tester) async {
      final rows = <Map<String, dynamic>>[];
      String? savedFor;
      final client = SupabaseClient('https://example.invalid', 'test',
          isolate: LocalJson(), httpClient: MockClient((request) async {
        final endpoint = request.url.pathSegments.last;
        dynamic result = [];
        if (endpoint == 'shops')
          result = [
            {'name': 'Studio', 'unit': 'cm', 'currency': 'AFN'}
          ];
        if (endpoint == 'customers') {
          if (request.method == 'POST') {
            final row = <String, dynamic>{
              ...jsonDecode(request.body) as Map<String, dynamic>,
              'id': 'new-id'
            };
            rows.add(row);
            result = row;
          } else {
            result = rows;
          }
        }
        if (endpoint == 'v03_save_measurement') {
          savedFor = jsonDecode(request.body)['c'];
          result = 'version-id';
        }
        return http.Response(jsonEncode(result), 200,
            request: request, headers: {'content-type': 'application/json'});
      }));
      addTearDown(() => client.dispose());
      await tester.pumpWidget(MaterialApp(
          home: Workspace(
              client: client,
              member: const {
                'name': 'Test',
                'role': 'owner',
                'shop_id': 'shop',
                'shops': {'name': 'Studio', 'unit': 'cm', 'currency': 'AFN'}
              },
              onSwitch: () {})));
      await tester.pumpAndSettle();

      if (source != 'Home') {
        await tester.tap(find.text(source).first);
        await tester.pumpAndSettle();
      }
      await tester.tap(find
          .text(source == 'New order' ? 'Add customer' : 'New customer')
          .first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'Demo');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Required'), findsOneWidget);
      expect(rows, isEmpty);
      final phone = find.byType(TextFormField).at(1);
      await tester.enterText(phone, '---');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a phone number'), findsOneWidget);
      expect(rows, isEmpty);
      await tester.enterText(phone, '۰۷۰۱۲۳۴۵۶۷');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(rows.single['phone'], '۰۷۰۱۲۳۴۵۶۷');
      final studio =
          tester.widget<MeasurementStudio>(find.byType(MeasurementStudio));
      expect(studio.customer, 'Demo');
      expect(studio.unit, 'cm');
      expect(studio.old, isEmpty);
      expect(rows.single['full_name'], 'Demo');
      if (source == 'Home') {
        await tester.enterText(find.byType(TextFormField).first, '25');
        final notes = find.byKey(const ValueKey('measurement-notes'));
        await tester.dragUntilVisible(
            notes, find.byType(ListView).first, const Offset(0, -350));
        await tester.pumpAndSettle();
        await tester.enterText(notes, 'Keep design');
        tester.view.viewInsets =
            FakeViewPadding(bottom: 260 * tester.view.devicePixelRatio);
        addTearDown(tester.view.resetViewInsets);
        await tester.pumpAndSettle();
        final button = find.widgetWithText(FilledButton, 'Save measurements');
        expect(
            tester.getBottomLeft(button).dy,
            lessThanOrEqualTo(
                tester.getSize(find.byType(Scaffold).last).height - 260));
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(savedFor, 'new-id');
      } else {
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(savedFor, isNull);
        expect(find.text('Demo'), findsWidgets);
      }
      expect(rows.length, 1);
      expect(tester.takeException(), isNull);
    });
  }
}
