import 'package:dot_tailor/main.dart';
import 'package:dot_tailor/garment_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main(){
 test('Inch fractions display without rounding other values',(){
   expect(productionMeasure(12.5,'in'),'12½');
   expect(productionMeasure(5.75,'in'),'5¾');
   expect(productionMeasure(0.125,'in'),'⅛');
   expect(productionMeasure(12.3,'in'),'12.3');
   expect(productionMeasure(12.5,'cm'),'12.5');
 });
 testWidgets('Production card displays saved snapshot and selected designs',(tester)async{
   await tester.pumpWidget(MaterialApp(home:ProductionCard(order:{
     'number':24,'garment':'Perahan Tunban','quantity':2,'status':'Stitching','due_date':'2027-01-05','simple':true,
     'snapshot':{'unit':'in','values':{'qad':23,'astin':12.5}},
     'notes':const StyleNote('White fabric',{'hem':'round'}).encode(),
   },actions:const {'next':'Move to'},next:'Finishing')));
   await tester.pumpAndSettle();
   expect(find.text('12½'),findsOneWidget);
   expect(find.text('Total price'),findsNothing);
   expect(find.text('Customer'),findsNothing);
   await tester.scrollUntilVisible(find.byKey(const ValueKey('style:hem:round')),200,scrollable:find.byType(Scrollable).first);
   expect(find.byKey(const ValueKey('style:hem:round')),findsOneWidget);
   expect(tester.takeException(),isNull);
 });
 testWidgets('Owner approval requires all nine checks',(tester)async{
   await tester.pumpWidget(const MaterialApp(home:ProductionCard(order:{'number':1,'simple':true,'status':'Quality check'},actions:{'next':'Approve quality'},next:'Ready')));
   await tester.pumpAndSettle();
   final button=find.widgetWithText(FilledButton,'Approve quality');
   expect(tester.widget<FilledButton>(button).onPressed,isNull);
   for(final label in ['Measurements checked','Collar matches selected design','Sleeves and cuffs checked','Pockets and placket checked','Stitching quality checked','Garments finished and clean','Buttons checked','Garments ironed','Garments packed']){
     final tile=find.widgetWithText(CheckboxListTile,label);
     await tester.scrollUntilVisible(tile,180,scrollable:find.byType(Scrollable).first);
     await tester.ensureVisible(tile);await tester.pumpAndSettle();
     await tester.tap(tile);await tester.pumpAndSettle();
   }
   expect(tester.widget<FilledButton>(button).onPressed,isNotNull);
   expect(tester.takeException(),isNull);
 });
}
