import 'package:dot_tailor/main.dart';
import 'package:dot_tailor/localisation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main(){
 test('Pashto errors show a useful translated message',(){
   expect(localError('ps','AuthException: Invalid login credentials'),contains('پټنوم'));
   expect(localError('fa','PostgrestException: Not authorized'),contains('اجازه'));
   expect(localError('ps','Unexpected server detail'),translate('ps','Something went wrong. Please try again.'));
 });
 testWidgets('Pashto settings fit a narrow phone and hide editing for employees',(tester)async{
  await tester.binding.setSurfaceSize(const Size(320,640));
  addTearDown(()=>tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(LanguageScope(language:'ps',child:MaterialApp(home:Directionality(textDirection:TextDirection.rtl,child:TailorSettings(
    shopName:'Zia',currency:'AFN',unit:'in',accountName:'Khan',email:'',role:'employee',canEditShop:false,onSaveShop:(_name,_unit)async{},
  )))));
  await tester.pumpAndSettle();
  expect(find.text('تنظیمات'),findsOneWidget);
  expect(find.byKey(const ValueKey('language:ps')),findsOneWidget);
  await tester.scrollUntilVisible(find.text('AFN'),200);
  expect(find.text(translate('ps','Edit shop details')),findsNothing);
  expect(tester.takeException(),isNull);
 });
 testWidgets('Owner can edit default unit and shop name without changing currency',(tester)async{
  String? savedName,savedUnit;
  await tester.pumpWidget(MaterialApp(home:TailorSettings(shopName:'Zia',currency:'AFN',unit:'in',accountName:'Owner',email:'',role:'owner',canEditShop:true,onSaveShop:(name,unit)async{savedName=name;savedUnit=unit;})));
  await tester.pumpAndSettle();
  final edit=find.widgetWithText(OutlinedButton,'Edit shop details');
  await tester.scrollUntilVisible(edit,200);
  await tester.ensureVisible(edit);await tester.pumpAndSettle();
  expect(edit.hitTestable(),findsOneWidget);
  await tester.tap(edit);await tester.pumpAndSettle();
  expect(find.byType(AlertDialog),findsOneWidget);
  await tester.enterText(find.byType(TextFormField),'Zia Tailor');
  await tester.tap(find.widgetWithText(FilledButton,'Save'));await tester.pumpAndSettle();
  expect(savedName,'Zia Tailor');expect(savedUnit,'in');
  expect(tester.takeException(),isNull);
 });
}
