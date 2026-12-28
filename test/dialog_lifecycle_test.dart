import 'package:dot_tailor/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Save focused form and replace the underlying screen after dismissal', (tester) async {
    Map<String,String>? saved;
    await tester.pumpWidget(MaterialApp(home: StatefulBuilder(builder: (context, setState) {
      return Scaffold(body: Center(child: saved != null
        ? Text('Saved: ${saved!['name']} / ${saved!['unit']}')
        : FilledButton(onPressed: () async {
            final result = await editFields(context, 'Create shop', [
              const Field('name', 'Shop name'),
              const Field('unit', 'Unit', 'in', ['in','cm']),
            ]);
            if (context.mounted && result != null) setState(() => saved = result);
          }, child: const Text('Open form'))));
    })));
    await tester.tap(find.text('Open form'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Sample shop');
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('cm').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Saved: Sample shop / cm'), findsOneWidget);
  });

  testWidgets('Repeated cancel and reopen does not dispose active controllers', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Builder(builder: (context) =>
      TextButton(onPressed: () async {
        await editFields(context, 'Customer details', const [Field('name','Name')]);
      }, child: const Text('Open'))))));
    for (var i=0; i<3; i++) {
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Test');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Open'), findsOneWidget);
    }
  });

  testWidgets('Sequential dialogs wait for the first route to finish', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Builder(builder: (context) =>
      TextButton(onPressed: () async {
        final first = await stableDialog<bool>(context, (ctx) => AlertDialog(
          title: const Text('First'), actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Continue'))]));
        if (first == true && context.mounted) {
          await editFields(context, 'Second', const [Field('name','Name')]);
        }
      }, child: const Text('Start'))))));
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Second'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
