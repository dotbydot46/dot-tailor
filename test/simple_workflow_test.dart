import 'package:dot_tailor/main.dart';
import 'package:dot_tailor/order_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Map<String,String> actions(String status,{bool worker=false,bool solo=false,bool contacted=false}) =>
    shopActions({'simple':true,'status':status,if(contacted)'contacted_at':'today'},
      worker:worker,owner:!worker,canAssign:!solo,unpaid:false);

  test('solo and existing orders can finish without stage buttons',(){
    expect(actions('New',solo:true).keys,['complete']);
    for(final status in ['Assigned','Cutting','Stitching','Trouser stitching','Finishing','Quality check']){
      expect(shopStatus({'status':status}),'In progress');
      expect(actions(status).containsKey('complete'),isTrue);
    }
    expect(actions('Assigned',worker:true).keys,['complete']);
    expect(actions('Quality check',worker:true),isEmpty);
    expect(actions('Ready',worker:true),isEmpty);
    expect(actions('Ready').keys,['contact','deliver']);
    expect(actions('Ready',contacted:true).keys,['deliver']);
    expect(shopStatus({'status':'Ready','contacted_at':'today'}),'Awaiting collection');
    for(final status in ['Delivered','On hold','Cancelled']){
      expect(actions(status),isEmpty);
    }
  });

  testWidgets('simple card has a completion action without a checklist',(tester) async {
    await tester.pumpWidget(MaterialApp(home: ProductionCard(
      order:const {'simple':true,'status':'Cutting','number':3},actions:actions('Cutting',solo:true))));
    expect(find.text('Complete order'),findsOneWidget);
    expect(find.text('Cutting'),findsNothing);
    expect(find.byType(CheckboxListTile),findsNothing);
    expect(find.text('Assign'),findsNothing);
  });

  testWidgets('measurements can be added while creating a solo order',(tester)async{
    await tester.pumpWidget(MaterialApp(home:OrderEditor(customer:'Demo',currency:'AFN',
      measurements:const [],employees:const [],defaultUnit:'cm',
      onMeasure:(g,u,n,v)async=>{'id':'saved','unit':u,'garment':g,'created_at':'2026-12-28','values':{'qad':70},'notes':'Test note'})));
    expect(find.text('Save measurements before continuing.'),findsOneWidget);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton,'Next')).onPressed,isNull);
    await tester.tap(find.text('New measurements'));
    await tester.pumpAndSettle();
    expect(find.textContaining('2026-12-28'),findsOneWidget);
    await tester.scrollUntilVisible(find.text('Test note'),150,scrollable:find.byType(Scrollable).first);
    expect(find.text('Test note'),findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Delivery and payment'),findsOneWidget);
    expect(find.text('Assign employee (optional)'),findsNothing);
  });
}
