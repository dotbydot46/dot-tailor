import 'package:dot_tailor/order_editor.dart';
import 'package:dot_tailor/localisation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dot_tailor/main.dart' show OrderCustomerPage;

void main(){
  test('customer matching handles local digits and phone punctuation', () {
    const row = {'name': 'Safi', 'phone': '+93 (۷۰) 123-4567'};
    for (final term in ['SAfi', ' ۷۰۱۲۳ ', '٧٠١٢٣', '+93 70', '1234567']) {
      expect(matchesCustomer(row, term), isTrue, reason: term);
    }
    for (final term in ['+', 'abc123', '999', 'null']) {
      expect(matchesCustomer(row, term), isFalse, reason: term);
    }
    expect(matchesCustomer({'phone': null}, 'null'), isFalse);
  });

  testWidgets('order picker filters by phone and clears an empty result', (tester) async {
    await tester.pumpWidget(MaterialApp(home: OrderCustomerPage(
      customers: () => [
        {'name': 'Ali', 'phone': '070 123-4567'},
        {'name': 'Safi', 'phone': '079 987-6543'},
      ],
      onAdd: () async {},
    )));
    await tester.enterText(find.byType(TextField), '۰۷۰۱');
    await tester.pump();
    expect(find.text('Ali'), findsOneWidget);
    expect(find.text('Safi'), findsNothing);
    await tester.enterText(find.byType(TextField), '555');
    await tester.pump();
    expect(find.text('No matching customers'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.clear));
    await tester.pump();
    expect(find.text('Safi'), findsOneWidget);
    expect(find.text('Ali'), findsOneWidget);
  });

 test('reject invalid order amounts and quantities',(){
   expect(orderValidation('1','1000','400'),isNull);
   expect(orderValidation('0','1000','400'),isNotNull);
   expect(orderValidation('1001','1000','400'),isNotNull);
   expect(orderValidation('1.5','1000','400'),isNotNull);
   expect(orderValidation('1','-1','0'),isNotNull);
   expect(orderValidation('1','100','101'),isNotNull);
   expect(orderValidation('1','100','NaN'),isNotNull);
   expect(orderValidation('1','Infinity','0'),isNotNull);
 });
 test('Afghan keyboard digits are normalized before validation and submission',(){
   expect(normalizeOrderNumber('۱۲۳٫۵۰'),'123.50');
   expect(parseOrderQuantity('۲'),2);
   expect(parseOrderAmount('١٥٠٠٫٢٥'),1500.25);
   expect(orderValidation('۲','۱۵۰۰','۵۰۰'),isNull);
   expect(orderValidation('۱','۱۰۰','۱۰۱'),isNotNull);
   expect(parseOrderAmount('1.005'),isNull);
   expect(parseOrderAmount('1e3'),isNull);
   expect(parseOrderAmount('-20'),isNull);
 });
 testWidgets('Order wizard reviews payment and returns original measurement ID',(tester)async{
   Map<String,dynamic>? saved;
   await tester.pumpWidget(MaterialApp(home:Builder(builder:(context)=>Scaffold(body:TextButton(
     onPressed:()async{saved=await Navigator.of(context).push<Map<String,dynamic>>(MaterialPageRoute(builder:(_)=>const OrderEditor(customer:'Demo Khan',currency:'AFN',measurements:[{'id':'measure-1','garment':'Perahan Tunban','unit':'cm','created_at':'2026-12-28T09:00:00Z','values':{'qad':100},'notes':'Keep original'}],employees:[])));},
     child:const Text('Open'),
   )))));
   await tester.tap(find.text('Open'));await tester.pumpAndSettle();
   expect(find.text('Garment and measurements'),findsOneWidget);
   await tester.tap(find.text('Next'));await tester.pumpAndSettle();
   final total=find.widgetWithText(TextFormField,'Total price');
   final advance=find.widgetWithText(TextFormField,'Advance payment');
   await tester.ensureVisible(total);await tester.enterText(total,'۱۰۰۰');
   await tester.ensureVisible(advance);await tester.enterText(advance,'۴۰۰');
   await tester.tap(find.text('Next'));await tester.pumpAndSettle();
   expect(find.text('Review order'),findsOneWidget);
   await tester.scrollUntilVisible(find.text('AFN 600'), 150, scrollable:find.byType(Scrollable).first);
   expect(find.text('AFN 600'),findsOneWidget);
   await tester.tap(find.widgetWithText(FilledButton,'Create order'));await tester.pumpAndSettle();
   expect(saved?['m'],'measure-1');expect(saved?['p'],1000);expect(saved?['a'],400);
   expect(saved?['n'],'Keep original');
   expect(tester.takeException(),isNull);
 });
 testWidgets('Pashto order progress translates stage labels',(tester)async{
   await tester.pumpWidget(LanguageScope(language:'ps',child:const MaterialApp(home:Scaffold(body:ProductionProgress(status:'Stitching')))));
   expect(find.text('کمیس ګنډل'),findsOneWidget);
   expect(tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value,4/9);
 });
}
