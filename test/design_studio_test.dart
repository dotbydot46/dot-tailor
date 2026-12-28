import 'package:dot_tailor/garment_preferences.dart';
import 'package:dot_tailor/measurement_studio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main(){
 test('quick card uses eight original keys and leaves nine advanced fields',(){
   expect(quickMeasurements.map((i)=>tailorFields[i][0]).toList(),['qad','astin','shana','yakhan','sina','daman','partoog_qad','pacha']);
   expect(tailorFields.length-quickMeasurements.length,9);
 });
 test('fractional, local digit and decimal measurements are converted safely',(){
   for(final s in ['12½','12 1/2','۱۲ ۱/۲','١٢٫٥','12.5']){expect(parseMeasurement(s),12.5);}
   expect(parseMeasurement('16¼'),16.25);
   expect(parseMeasurement('5¾'),5.75);
   expect(parseMeasurement('1/8'),0.125);
   for(final s in ['','0','-1','1/0','Infinity','NaN','abc']){expect(parseMeasurement(s),isNull);}
 });
 test('new design keys coexist with old preferences and versioned notes',(){
   final source=StyleNote('Original notes',{'fit':'loose','hem':'round','sleeve':'card_slit','thread':'shiny','stitch':'single'});
   final restored=StyleNote.decode(source.encode());
   expect(restored.notes,source.notes);expect(restored.preferences,source.preferences);
   final order=Map<String,String>.of(restored.preferences)..['hem']='square';
   expect(StyleNote.decode(StyleNote(restored.notes,order).encode()).preferences['hem'],'square');
   expect(restored.preferences['hem'],'round');
 });
 testWidgets('visual checklist toggles a selected option',(tester) async {
   final selections=<String,String>{};
   await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:StatefulBuilder(builder:(context,setState)=>StylePreferences(
     lang:'en',values:selections,initiallyExpanded:true,
     onChanged:(key,value)=>setState((){if(value.isEmpty){selections.remove(key);}else{selections[key]=value;}}),
   ))))));
   await tester.pumpAndSettle();
   final regular=find.byKey(const ValueKey('style:fit:regular'));
   await tester.ensureVisible(regular);await tester.tap(regular);await tester.pumpAndSettle();
   expect(selections['fit'],'regular');
   await tester.tap(regular);await tester.pumpAndSettle();
   expect(selections.containsKey('fit'),isFalse);
   expect(tester.takeException(),isNull);
 });
}
