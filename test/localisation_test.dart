import 'package:dot_tailor/brand_logo.dart';
import 'package:dot_tailor/localisation.dart';
import 'package:dot_tailor/main.dart';
import 'package:dot_tailor/measurement_studio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main(){
 testWidgets('Login brand remains fixed across languages and text stays in the email field',(tester)async{
   await tester.binding.setSurfaceSize(const Size(390,844));
   addTearDown(()=>tester.binding.setSurfaceSize(null));
   final before=appLanguage.value;
   addTearDown(()=>appLanguage.value=before);
   appLanguage.value='ps';
   await tester.pumpWidget(ValueListenableBuilder<String>(valueListenable:appLanguage,builder:(context,lang,_)=>LanguageScope(language:lang,child:MaterialApp(
     theme:dotTheme(Brightness.light,rtl:lang!='en'),
     home:Directionality(textDirection:lang=='en'?TextDirection.ltr:TextDirection.rtl,child:const Login()),
   ))));
   await tester.pumpAndSettle();
   final brand=find.byKey(const ValueKey('login-brand'));
   final footer=find.byKey(const ValueKey('login-footer'));
   final origin=tester.getTopLeft(brand);
   final size=tester.getSize(brand);
   final footerOrigin=tester.getTopLeft(footer);
   await tester.enterText(find.byType(TextField).first,'test@example.com');
   FocusManager.instance.primaryFocus?.unfocus();
   await tester.pumpAndSettle();
   for(final lang in ['fa','en','ps']){
    final menu=find.byKey(const ValueKey('login-language-menu'));
    expect(tester.getCenter(menu).dx,greaterThan(300));
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey('login-language-$lang')));
    await tester.pumpAndSettle();
    expect(appLanguage.value,lang);
    expect(tester.getTopLeft(brand),origin);
    expect(tester.getSize(brand),size);
    expect(tester.getTopLeft(footer),footerOrigin);
    expect(find.text('test@example.com'),findsOneWidget);
    expect(find.text(translate(lang,'Password')),findsOneWidget);
    expect(find.text('Learn Build and Teach'),findsOneWidget);
    expect(find.text('Tailor'),findsOneWidget);
    expect(find.text('Academy'),findsOneWidget);
    expect(find.byType(DotBrandLogo),findsNWidgets(2));
    for(final element in tester.elementList(find.descendant(of:find.byType(DotBrandLogo),matching:find.byType(Image)))){
      expect(Directionality.of(element),TextDirection.ltr);
    }
    expect(tester.takeException(),isNull);
   }
 });
 testWidgets('Login remains usable in dark mode at large text size',(tester)async{
   await tester.binding.setSurfaceSize(const Size(320,640));
   addTearDown(()=>tester.binding.setSurfaceSize(null));
   await tester.pumpWidget(LanguageScope(language:'ps',child:MaterialApp(
     theme:dotTheme(Brightness.dark,rtl:true),
     builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(textScaler:TextScaler.linear(1.5)),child:child!),
     home:const Directionality(textDirection:TextDirection.rtl,child:Login()),
   )));
   await tester.pumpAndSettle();
   await tester.ensureVisible(find.text(translate('ps','Sign in')));
   expect(find.text(translate('ps','Sign in')),findsOneWidget);
   await tester.ensureVisible(find.text(translate('ps','Create an account')));
   expect(tester.takeException(),isNull);
 });
 test('Registration accepts eight characters and validates email addresses',(){
   expect(validNewPassword('seven77'),isFalse);
   expect(validNewPassword('eight888'),isTrue);
   expect(validAuthEmail('user@example.com'),isTrue);
   expect(validAuthEmail('invalid-email'),isFalse);

 });
 test('Auth callback accepts only exact PKCE code URLs',(){
   expect(authCallbackCode(Uri.parse('$confirmRedirect?code=test')), 'test');
   expect(authCallbackCode(Uri.parse('$recoveryRedirect?code=test')), 'test');
   expect(authCallbackCode(Uri.parse('$recoveryRedirect#access_token=untrusted')),isNull);
   expect(authCallbackCode(Uri.parse('$recoveryRedirect?code=a&code=b')),isNull);
   expect(authCallbackCode(Uri.parse('$recoveryRedirect?code=test&error=expired')),isNull);
   expect(authCallbackCode(Uri.parse('https://example.com/recovery?code=test')),isNull);
 });
 testWidgets('Confirmation screen explains email link without asking for OTP',(tester)async{
   await tester.pumpWidget(const MaterialApp(home:Login(initialStep:AuthStep.confirm)));
   expect(find.text('Open the confirmation link in your email.'),findsOneWidget);
   expect(find.byType(TextField),findsOneWidget);
   expect(find.text('Resend email'),findsOneWidget);
   expect(find.text('Back to sign in'),findsOneWidget);
 });
 testWidgets('Password recovery opens a simple email-only form',(tester)async{
   await tester.pumpWidget(const MaterialApp(home:Login()));
   final forgot=find.text('Forgot password?');
   await tester.ensureVisible(forgot);
   await tester.tap(forgot);await tester.pumpAndSettle();
   expect(find.text('Send reset link'),findsOneWidget);
   expect(find.byType(TextField),findsOneWidget);
   await tester.ensureVisible(find.text('Send reset link'));
   await tester.tap(find.text('Send reset link'));await tester.pumpAndSettle();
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
   final ctx = tester.element(scaffold);
   expect(Localizations.localeOf(ctx).languageCode,'ps');
   expect(MaterialLocalizations.of(ctx).cancelButtonLabel,'لغوه کول');
   expect(Directionality.of(tester.element(scaffold)),TextDirection.rtl);
   appLanguage.value='fa';
   await tester.pumpAndSettle();
   expect(Localizations.localeOf(tester.element(scaffold)).languageCode,'fa');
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
