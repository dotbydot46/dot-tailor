import 'package:dot_tailor/localisation.dart';
import 'package:dot_tailor/main.dart';
import 'package:dot_tailor/measurement_studio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main(){
 test('Registration accepts eight characters and validates local email codes',(){
   expect(validNewPassword('seven77'),isFalse);
   expect(validNewPassword('eight888'),isTrue);
   expect(validAuthEmail('user@example.com'),isTrue);
   expect(validAuthEmail('invalid-email'),isFalse);
   expect(validEmailCode('۱۲۳۴۵۶'),isTrue);
   expect(validEmailCode('12345'),isFalse);
 });
 testWidgets('Password recovery opens a simple email-only form',(tester)async{
   await tester.pumpWidget(const MaterialApp(home:Login()));
   final forgot=find.text('Forgot password?');
   await tester.ensureVisible(forgot);
   await tester.tap(forgot);await tester.pumpAndSettle();
   expect(find.text('Send recovery code'),findsOneWidget);
   expect(find.byType(TextField),findsOneWidget);
   await tester.ensureVisible(find.text('Send recovery code'));
   await tester.tap(find.text('Send recovery code'));await tester.pumpAndSettle();
   expect(find.text('Enter a valid email address.'),findsOneWidget);
   final back=find.text('Back to sign in');await tester.ensureVisible(back);await tester.tap(back);await tester.pumpAndSettle();
   expect(find.text('Welcome to Dot Tailor'),findsOneWidget);
   expect(tester.takeException(),isNull);
 });
 testWidgets('Recovery session displays new password and confirmation before any shop screen',(tester)async{
   await tester.pumpWidget(const MaterialApp(home:Login(recoverySession:true)));
   expect(find.text('Set new password'),findsOneWidget);
   expect(find.byType(TextField),findsNWidgets(2));
   expect(find.text('Save password'),findsOneWidget);
   expect(tester.takeException(),isNull);
 });
 test('all languages keep stable application keys and measurement keys',(){
   expect(translate('en','Orders'),'Orders');
   expect(translate('ps','Orders'),'فرمایشونه');
   expect(translate('fa','Orders'),'سفارش‌ها');
   expect(translate('ps','Unknown customer name'),'Unknown customer name');
   expect(measurementLabel('ps','astin'),'لستوڼی');
   expect(measurementLabel('fa','partoog_qad'),'قد تنبان');
   expect(tailorFields.length,17);
 });
 testWidgets('Application locale changes between RTL and LTR',(tester) async{
   final previous=appLanguage.value;
   addTearDown(()=>appLanguage.value=previous);
   appLanguage.value='ps';
   await tester.pumpWidget(const DotTailor());
   await tester.pumpAndSettle();
   final scaffold=find.byType(Scaffold);
   expect(Directionality.of(tester.element(scaffold)),TextDirection.rtl);
   appLanguage.value='fa';
   await tester.pumpAndSettle();
   expect(Directionality.of(tester.element(scaffold)),TextDirection.rtl);
   appLanguage.value='en';
   await tester.pumpAndSettle();
   expect(Directionality.of(tester.element(scaffold)),TextDirection.ltr);
   expect(tester.takeException(),isNull);
 });
 for(final lang in ['ps','fa']){
   testWidgets('Login labels fit narrow layout in $lang',(tester) async{
     await tester.binding.setSurfaceSize(const Size(320,640));
     addTearDown(()=>tester.binding.setSurfaceSize(null));
     await tester.pumpWidget(LanguageScope(language:lang,child:MaterialApp(
       theme:dotTheme(Brightness.light),
       home:const Directionality(textDirection:TextDirection.rtl,child:Login()),
     )));
     await tester.pumpAndSettle();
     expect(find.text(translate(lang,'Email address')),findsOneWidget);
     expect(find.text(translate(lang,'Password')),findsOneWidget);
     await tester.ensureVisible(find.text(translate(lang,'Create an account')));
     await tester.tap(find.text(translate(lang,'Create an account')));
     await tester.pumpAndSettle();
     expect(find.text(translate(lang,'Create your account')),findsOneWidget);
     expect(tester.takeException(),isNull);
   });
 }
}
