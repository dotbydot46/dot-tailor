import 'package:dot_tailor/main.dart';
import 'package:dot_tailor/order_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const customer = {'id': 'first', 'name': 'Ali', 'phone': '+93 700-111-222'};
  test('Formatted Afghan numbers match without matching another country', () {
    for (final input in ['۰۷۰۰۱۱۱۲۲۲', '٠٧٠٠١١١٢٢٢', '0093 (700) 111222']) {
      expect(phoneKey(input), phoneKey(customer['phone']!));
      expect(matchesCustomer(customer, input), isTrue);
    }
    expect(phoneKey('+44 700111222'), isNot(phoneKey(customer['phone']!)));
    expect(matchesCustomer(customer, '--'), isFalse);
    expect(matchesCustomer(customer, '111-222'), isTrue);
  });

  for (final useExisting in [true, false]) {
    testWidgets('Review a shared number, use existing = $useExisting',
        (t) async {
      RowData? selected;
      Map<String, String>? saved;
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: Builder(
                  builder: (context) => TextButton(
                      onPressed: () async {
                        saved = await editFields(
                            context,
                            'Add customer',
                            const [
                              Field('name', 'Full name'),
                              Field('phone', 'Phone')
                            ],
                            duplicates: (input) =>
                                phoneKey(input) == phoneKey(customer['phone']!)
                                    ? [customer]
                                    : [],
                            onExisting: (row) => selected = row);
                      },
                      child: const Text('Start'))))));
      Future<void> tap(String name) async {
        await t.tap(find.text(name));
        await t.pumpAndSettle();
      }

      await tap('Start');
      await t.enterText(find.byType(TextFormField).first, 'New name');
      await t.enterText(find.byType(TextFormField).last, '0700111222');
      await tap('Cancel');
      await tap('Keep editing');
      await tap('Save');
      await tap('Keep editing');
      expect(find.text('New name'), findsOneWidget);
      await tap('Save');
      await tap(useExisting ? 'Ali' : 'Save anyway');
      expect(selected?['id'], useExisting ? 'first' : null);
      expect(saved?['name'], useExisting ? null : 'New name');
      expect(find.byType(AlertDialog), findsNothing);
    });
  }
}
