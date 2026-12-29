import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:app_links/app_links.dart';
import 'brand_logo.dart';
import 'login_visual.dart';
import 'local_shop.dart';
import 'measurement_studio.dart';
import 'garment_preferences.dart';
import 'localisation.dart';
import 'order_editor.dart';
import 'customer_directory.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

part 'customer_records.dart';
part 'shop_dashboard.dart';
part 'local_entry.dart';
part 'desktop_monitor.dart';
part 'desktop.dart';
part 'print_sheets.dart';

const url = String.fromEnvironment('SUPABASE_URL');
const key = String.fromEnvironment('SUPABASE_KEY');
const stages = ['New','Assigned','Cutting','Stitching','Trouser stitching','Finishing','Quality check','Ready','Delivered'];
const measurementFields = ['Neck','Shoulder','Chest','Waist','Hip','Sleeve length','Arm circumference','Cuff','Shirt length','Trouser length','Thigh','Knee','Ankle','Inside leg'];
SupabaseClient get api => Supabase.instance.client;
typedef RowData = Map<String,dynamic>;
List<RowData> rows(dynamic data) => (data as List).map((e)=>Map<String,dynamic>.from(e as Map)).toList();
String val(RowData r,String key) => (r[key]??'').toString();
num money(dynamic n) => num.tryParse('$n')??0;
String dateNow() => DateTime.now().toIso8601String().substring(0,10);
String? nextStatus(String status) {final i=stages.indexOf(status);return i>=0&&i<stages.length-1?stages[i+1]:null;}

Future<void> main() async {
 WidgetsFlutterBinding.ensureInitialized();
 await loadLanguage();
 if(url.isNotEmpty&&key.isNotEmpty) await Supabase.initialize(url:url,publishableKey:key,authOptions:const FlutterAuthClientOptions(authFlowType:AuthFlowType.pkce,detectSessionInUri:false));
 runApp(const DotTailor());
}
const dotNavy = Color(0xff172d3c);
const dotTeal = Color(0xff106e68);
const dotMint = Color(0xff25d6b3);
const dotPale = Color(0xffeaf5f2);

ThemeData dotTheme(Brightness brightness,{bool rtl=false}) {
  final dark = brightness == Brightness.dark;
  final colors = ColorScheme.fromSeed(seedColor: dotTeal, brightness: brightness);
  final base = ThemeData(useMaterial3: true, colorScheme: colors);
  final type = base.textTheme; // Do not scale nullable framework font sizes with TextTheme.apply.
  final outline = OutlineInputBorder(borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: colors.outlineVariant));
  return base.copyWith(
    scaffoldBackgroundColor: dark ? const Color(0xff101e27) : const Color(0xfff4f7f6),
    appBarTheme: const AppBarTheme(backgroundColor: dotNavy, foregroundColor: Colors.white,
      elevation: 0, scrolledUnderElevation: 0, centerTitle: false),
    cardTheme: CardThemeData(color: colors.surface, elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: colors.outlineVariant.withAlpha(140)))),
    inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: colors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: outline, enabledBorder: outline,
      focusedBorder: outline.copyWith(borderSide: BorderSide(color: colors.primary, width: 2))),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
      minimumSize: const Size(48, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)))),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: dotTeal, foregroundColor: Colors.white, elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(18)))),
    navigationBarTheme: NavigationBarThemeData(height: 76, elevation: 0,
      labelTextStyle: WidgetStatePropertyAll(base.textTheme.labelSmall?.copyWith(fontSize:11,fontWeight:FontWeight.w600)),
      backgroundColor: colors.surface, indicatorColor: dark ? colors.secondaryContainer : dotPale),
    dialogTheme: DialogThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
    textTheme: type.copyWith(
      headlineMedium: type.headlineMedium?.copyWith(fontWeight: FontWeight.w700,height:rtl?1.4:null),
      titleLarge: type.titleLarge?.copyWith(fontWeight: FontWeight.w700,height:rtl?1.4:null),
      titleMedium: type.titleMedium?.copyWith(fontWeight: FontWeight.w600,height:rtl?1.4:null),
      bodyLarge: type.bodyLarge?.copyWith(height:rtl?1.5:null),
      bodyMedium: type.bodyMedium?.copyWith(height:rtl?1.5:null),
      bodySmall: type.bodySmall?.copyWith(height:rtl?1.5:null)),
  );
}

class DotTailor extends StatelessWidget {
 const DotTailor({super.key});
 @override Widget build(BuildContext context) => ValueListenableBuilder<String>(valueListenable:appLanguage,builder:(context,lang,_)=>LanguageScope(language:lang,child:ValueListenableBuilder<ThemeMode>(valueListenable:appTheme,builder:(context,mode,_)=>MaterialApp(
   // Flutter's built-in controls do not fully support Pashto; use Persian for framework strings only.
   // App labels still use LanguageScope('ps') and RTL.
   locale: Locale(lang=='ps'?'fa':lang),
   supportedLocales: const [Locale('en'),Locale('fa')],
   localizationsDelegates: GlobalMaterialLocalizations.delegates,
   builder: (context,child)=>Directionality(textDirection:lang=='en'?TextDirection.ltr:TextDirection.rtl,child:child!),
   title: 'Dot Tailor', debugShowCheckedModeBanner: false,
   theme: dotTheme(Brightness.light,rtl:lang!='en'), darkTheme: dotTheme(Brightness.dark,rtl:lang!='en'), themeMode:mode,
   home: url.isEmpty || key.isEmpty
     ? const Scaffold(body: Center(child: Padding(padding: EdgeInsets.all(24),
       child: Tr('Dot Tailor needs a dedicated Supabase URL and publishable key. See README setup instructions.'))))
     : const AuthGate(),
 ))));
}

const minPasswordLength=8;
bool validAuthEmail(String email)=>RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email.trim());
bool validNewPassword(String password)=>password.length>=minPasswordLength;
const authScheme='com.dotbydot.dottailor';
const authHost='auth-callback';
const confirmRedirect='$authScheme://$authHost/confirm';
const recoveryRedirect='$authScheme://$authHost/recovery';
bool isDotAuthCallback(Uri uri)=>uri.scheme==authScheme&&uri.host==authHost&&
 uri.userInfo.isEmpty&&!uri.hasPort&&(uri.path=='/confirm'||uri.path=='/recovery');
String? authCallbackCode(Uri uri){
 if(!isDotAuthCallback(uri)||uri.queryParameters.containsKey('error')||uri.queryParameters.containsKey('error_code')||uri.fragment.isNotEmpty)return null;
 final codes=uri.queryParametersAll['code'];
 return codes!=null&&codes.length==1&&codes.single.isNotEmpty?codes.single:null;
}

class AuthGate extends StatefulWidget {
 const AuthGate({super.key});
 @override State<AuthGate> createState()=>_AuthGateState();
}
class _AuthGateState extends State<AuthGate>{
 StreamSubscription<AuthState>? sub;
 StreamSubscription<Uri>? links;
 Session? session;
 bool recovery=false,checkingInitial=true,exchanging=false;
 Uri? lastLink;
 String callbackNotice='';
 @override void initState(){
  super.initState();session=api.auth.currentSession;
  sub=api.auth.onAuthStateChange.listen((e){
   if(!mounted)return;
   setState((){
    session=e.session;
    if(e.event==AuthChangeEvent.passwordRecovery)recovery=true;
    if(e.event==AuthChangeEvent.signedOut)recovery=false;
   });
  },onError:(Object error){if(mounted)setState(()=>callbackNotice='Unable to connect. Check your internet connection and try again.');});
  final appLinks=AppLinks();
  links=appLinks.uriLinkStream.listen((uri){unawaited(handleLink(uri));},onError:(Object error){if(mounted)setState(()=>callbackNotice='Unable to open the email link. Request a new link.');});
  unawaited(initialLink(appLinks));
 }
 Future<void> initialLink(AppLinks appLinks)async{
  try{final uri=await appLinks.getInitialLink();if(uri!=null&&mounted)await handleLink(uri);}
  catch(_){if(mounted)setState(()=>callbackNotice='Unable to open the email link. Request a new link.');}
  finally{if(mounted)setState(()=>checkingInitial=false);}
 }
 Future<void> handleLink(Uri uri)async{
  if(!mounted||!isDotAuthCallback(uri)||uri==lastLink||exchanging)return;
  // Never accept bearer tokens from a custom-scheme URI. Exchange only a PKCE
  // code bound to the verifier on this device. A path alone cannot grant access.
  lastLink=uri;
  final code=authCallbackCode(uri);
  if(code==null){
   if(session==null)setState(()=>callbackNotice=uri.path=='/confirm'?'Return to sign in after confirming your email.':'Unable to open the email link. Request a new link.');
   return;
  }
  // Do not let an incoming link silently replace an active shop session.
  if(session!=null)return;
  setState((){exchanging=true;callbackNotice='';});
  try{
   await api.auth.exchangeCodeForSession(code);
   if(!mounted)return;
   final verified=api.auth.currentSession;
   if(verified==null)throw StateError('No verified session');
   setState((){session=verified;recovery=recovery||uri.path=='/recovery';});
  }catch(_){
   if(mounted)setState(()=>callbackNotice='Unable to open the email link. Request a new link.');
  }finally{if(mounted)setState(()=>exchanging=false);}
 }
 @override void dispose(){links?.cancel();sub?.cancel();super.dispose();}
 @override Widget build(BuildContext context){
  if(checkingInitial||exchanging)return const Scaffold(body:Center(child:CircularProgressIndicator()));
  return session==null||recovery
   ? Login(recoverySession:recovery&&session!=null,callbackNotice:callbackNotice,onRecovery:(value){if(mounted)setState(()=>recovery=value);})
   : ShopGate(key:ValueKey(session!.user.id));
 }
}
enum AuthStep {login,register,confirm,forgot,recoveryLink,newPassword}
class Login extends StatefulWidget{
 final bool recoverySession;
 final ValueChanged<bool>? onRecovery;
 final String callbackNotice;
 final AuthStep initialStep;
 const Login({super.key,this.recoverySession=false,this.onRecovery,this.callbackNotice='',this.initialStep=AuthStep.login});
 @override State<Login> createState()=>_LoginState();
}
class _LoginState extends State<Login> {
 final email=TextEditingController(),password=TextEditingController(),confirmPassword=TextEditingController(),name=TextEditingController();
 AuthStep step=AuthStep.login;
 bool busy=false,showPassword=false;
 String error='',notice='';
 DateTime? lastSent;
 bool get register=>step==AuthStep.register;
 bool get reset=>step==AuthStep.newPassword;
 bool get linkStep=>step==AuthStep.confirm||step==AuthStep.recoveryLink;
 bool get passwordStep=>step==AuthStep.login||register||reset;
 @override void initState(){super.initState();step=widget.recoverySession?AuthStep.newPassword:widget.initialStep;notice=widget.callbackNotice;}
 @override void didUpdateWidget(Login oldWidget){super.didUpdateWidget(oldWidget);if(widget.recoverySession&&!oldWidget.recoverySession){step=AuthStep.newPassword;password.clear();confirmPassword.clear();}if(widget.callbackNotice!=oldWidget.callbackNotice&&widget.callbackNotice.isNotEmpty){notice=widget.callbackNotice;}}
 @override void dispose(){for(final c in [email,password,confirmPassword,name]){c.dispose();}super.dispose();}
 void move(AuthStep target){if(busy)return;setState((){step=target;error='';notice='';password.clear();confirmPassword.clear();showPassword=false;});}
 String get title=>switch(step){
  AuthStep.login=>'Welcome to Dot Tailor',AuthStep.register=>'Create your account',AuthStep.confirm=>'Confirm your email',
  AuthStep.forgot=>'Forgot password?',AuthStep.recoveryLink=>'Check your email',AuthStep.newPassword=>'Set new password',
 };
 String get actionLabel=>switch(step){
  AuthStep.login=>'Sign in',AuthStep.register=>'Register',AuthStep.confirm=>'Back to sign in',
  AuthStep.forgot=>'Send reset link',AuthStep.recoveryLink=>'Back to sign in',AuthStep.newPassword=>'Save password',
 };
 void fail(String key){if(mounted)setState((){error=key;notice='';});}
 bool canSend()=>lastSent==null||DateTime.now().difference(lastSent!).inSeconds>=60;
 Future<void> submit() async {
  if(busy)return;
  if(linkStep){move(AuthStep.login);return;}
  final address=email.text.trim(),secret=password.text;
  if(!reset&&!validAuthEmail(address)){fail('Enter a valid email address.');return;}
  if(register&&name.text.trim().isEmpty){fail('Enter your name.');return;}
  if((register||reset)&&!validNewPassword(secret)){fail('Use at least 8 characters for your password.');return;}
  if(step==AuthStep.login&&secret.isEmpty){fail('Enter your email and password.');return;}
  if(reset&&secret!=confirmPassword.text){fail('Passwords do not match.');return;}
  if((register||step==AuthStep.forgot)&&!canSend()){fail('Please wait 60 seconds before requesting another link.');return;}
  final requested=step;
  FocusManager.instance.primaryFocus?.unfocus();
  setState((){busy=true;error='';notice='';});
  try{
   switch(requested){
    case AuthStep.register:
     final result=await api.auth.signUp(email:address,password:secret,emailRedirectTo:confirmRedirect,data:{'display_name':name.text.trim()});
     if(result.session==null&&mounted){setState((){lastSent=DateTime.now();step=AuthStep.confirm;password.clear();notice=defaultTargetPlatform==TargetPlatform.windows?'Open the confirmation email on this PC.':'Open the confirmation link on this Android phone, then return to sign in.';});}
     break;
    case AuthStep.login:
     await api.auth.signInWithPassword(email:address,password:secret);
     break;
    case AuthStep.confirm:
     // Confirmation is completed through Supabase's email link.
     break;
    case AuthStep.forgot:
     await api.auth.resetPasswordForEmail(address,redirectTo:recoveryRedirect);
     if(mounted)setState((){lastSent=DateTime.now();step=AuthStep.recoveryLink;notice='If the account exists, a password reset link has been sent.';});
     break;
    case AuthStep.recoveryLink:
     break;
    case AuthStep.newPassword:
     await api.auth.updateUser(UserAttributes(password:secret));
     await api.auth.signOut();
     widget.onRecovery?.call(false);
     if(mounted)setState((){step=AuthStep.login;password.clear();confirmPassword.clear();notice='Password updated. Sign in with your new password.';});
     break;
   }
  } on AuthException catch(e){
   if(mounted){
    if(requested==AuthStep.login&&(e.code=='email_not_confirmed'||e.message.toLowerCase().contains('email not confirmed'))){
     setState((){step=AuthStep.confirm;password.clear();error='Email not confirmed';});
    }else{fail(e.message);}
   }
  } catch(_){fail('Unable to connect. Check your internet connection and try again.');}
  finally{if(mounted)setState(()=>busy=false);}
 }
 Future<void> resendLink()async{
  if(busy||!linkStep)return;
  if(!validAuthEmail(email.text)){fail('Enter a valid email address.');return;}
  if(!canSend()){fail('Please wait 60 seconds before requesting another link.');return;}
  setState(()=>busy=true);
  try{
   if(step==AuthStep.confirm){await api.auth.resend(type:OtpType.signup,email:email.text.trim(),emailRedirectTo:confirmRedirect);}
   else{await api.auth.resetPasswordForEmail(email.text.trim(),redirectTo:recoveryRedirect);}
   if(mounted)setState((){lastSent=DateTime.now();error='';notice='If the account exists, a new link has been sent.';});
  }on AuthException catch(e){fail(e.message);}
  catch(_){fail('Unable to connect. Check your internet connection and try again.');}
  finally{if(mounted)setState(()=>busy=false);}
 }
 Future<void> cancelRecovery()async{
  if(busy)return;
  setState(()=>busy=true);
  try{await api.auth.signOut();widget.onRecovery?.call(false);if(mounted)setState((){step=AuthStep.login;password.clear();confirmPassword.clear();error='';notice='';});}
  catch(_){fail('Unable to connect. Check your internet connection and try again.');}
  finally{if(mounted)setState(()=>busy=false);}
 }
 Widget passwordField(TextEditingController controller,String label,{bool confirmation=false})=>TextField(
  controller:controller,enabled:!busy,obscureText:!showPassword,autocorrect:false,enableSuggestions:false,
  autofillHints:register||reset?const [AutofillHints.newPassword]:const [AutofillHints.password],
  textInputAction:TextInputAction.done,onSubmitted:(_)=>submit(),textDirection:TextDirection.ltr,
  decoration:InputDecoration(labelText:tr(context,label),prefixIcon:const Icon(Icons.lock_outline),
   suffixIcon:confirmation?null:IconButton(tooltip:tr(context,showPassword?'Hide password':'Show password'),onPressed:busy?null:()=>setState(()=>showPassword=!showPassword),icon:Icon(showPassword?Icons.visibility_off:Icons.visibility))));
 @override Widget build(BuildContext context)=>Scaffold(
  body:SafeArea(child:Align(alignment:Alignment.topCenter,child:ConstrainedBox(
   constraints:const BoxConstraints(maxWidth:440),
   child:LayoutBuilder(builder:(context,viewport)=>SingleChildScrollView(
    keyboardDismissBehavior:ScrollViewKeyboardDismissBehavior.onDrag,
    child:ConstrainedBox(constraints:BoxConstraints(minHeight:viewport.maxHeight),
     child:Padding(padding:const EdgeInsets.fromLTRB(22,12,22,16),
      child:IntrinsicHeight(child:AutofillGroup(child:Column(
       crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        const Directionality(textDirection:TextDirection.ltr,child:Row(children:[
         Expanded(child:Align(alignment:Alignment.centerLeft,child:FittedBox(fit:BoxFit.scaleDown,child:DotTailorLogo(key:ValueKey('login-brand'))))),
         SizedBox(width:12),LoginLanguageMenu(),
        ])),
        if(step==AuthStep.login && viewport.maxHeight>=520)
         LoginVisual(height:(viewport.maxHeight*.19).clamp(98.0,164.0).toDouble()),
        const SizedBox(height:14),
        Tr(title,textAlign:TextAlign.center,style:Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight:FontWeight.w700)),
        const SizedBox(height:8),
        Tr(step==AuthStep.confirm?'Open the confirmation link in your email.':step==AuthStep.recoveryLink?(defaultTargetPlatform==TargetPlatform.windows?'Open the password reset email on this PC.':'Open the reset link on this Android phone to choose a new password.'):reset?'Choose a new password.':step==AuthStep.login?'Sign in to your account':'Your tailoring business, organised.',
          textAlign:TextAlign.center,style:Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height:24),
   if(register)...[TextField(controller:name,enabled:!busy,textCapitalization:TextCapitalization.words,decoration:InputDecoration(labelText:tr(context,'Your name'),prefixIcon:const Icon(Icons.person_outline))),const SizedBox(height:12)],
   if(!reset)...[TextField(controller:email,enabled:!busy&&!linkStep,keyboardType:TextInputType.emailAddress,textCapitalization:TextCapitalization.none,autocorrect:false,autofillHints:const [AutofillHints.email],textDirection:TextDirection.ltr,decoration:InputDecoration(labelText:tr(context,'Email address'),prefixIcon:const Icon(Icons.email_outlined))),const SizedBox(height:12)],
   if(passwordStep)passwordField(password,'Password'),
   if(reset)...[const SizedBox(height:12),passwordField(confirmPassword,'Confirm password',confirmation:true)],
   if(register||reset)const Padding(padding:EdgeInsets.only(top:8),child:Tr('Use at least 8 characters for your password.')),
   if(step==AuthStep.login)Align(alignment:AlignmentDirectional.centerEnd,child:TextButton(onPressed:busy?null:()=>move(AuthStep.forgot),child:const Tr('Forgot password?'))),
   if(error.isNotEmpty)Text(translations.containsKey(error)?tr(context,error):localError(LanguageScope.of(context),error),style:TextStyle(color:Theme.of(context).colorScheme.error)),
   if(notice.isNotEmpty)Card(child:Padding(padding:const EdgeInsets.all(12),child:Tr(notice))),
   const SizedBox(height:12),FilledButton(onPressed:busy?null:submit,child:Tr(busy?'Please wait…':actionLabel)),
   if(step==AuthStep.login)const SizedBox(height:10),
   if(step==AuthStep.login)OutlinedButton(onPressed:busy?null:()=>move(AuthStep.register),child:const Tr('Create an account'))
   else if(reset)TextButton(onPressed:busy?null:cancelRecovery,child:const Tr('Cancel'))
   else if(!linkStep)TextButton(onPressed:busy?null:()=>move(AuthStep.login),child:Tr(register?'Already registered? Sign in':'Back to sign in')),
   if(defaultTargetPlatform==TargetPlatform.windows && step==AuthStep.login && !busy)const LocalEntry(),
   if(linkStep)TextButton(onPressed:busy?null:resendLink,child:const Tr('Resend email')),
        const SizedBox(height:24),
        const Spacer(),
        const DotAcademyFooter(key:ValueKey('login-footer')),
       ],
      ))),
     ),
    ),
   )),
  ))),
 );
}

class ShopGate extends StatefulWidget{const ShopGate({super.key});@override State<ShopGate> createState()=>_ShopGateState();}
class _ShopGateState extends State<ShopGate>{List<RowData>? memberships;String? selected,error;bool busy=false;@override void initState(){super.initState();load();}Future<void> load() async{try{final uid=api.auth.currentUser!.id;final staff=rows(await api.from('shop_members').select('shop_id,role,display_name').eq('user_id',uid).eq('active',true));final workers=rows(await api.from('employees').select('shop_id,name').eq('user_id',uid).eq('active',true));final r=<RowData>[];for(final member in [...staff,...workers.where((w)=>!staff.any((m)=>m['shop_id']==w['shop_id'])).map((w)=>{...w,'role':'employee'})]){final shopData=await api.from('shops').select('name,currency,unit').eq('id',member['shop_id']).maybeSingle();if(shopData!=null)r.add({...member,'name':member['name']??(val(member,'display_name').isNotEmpty?member['display_name']:member['role']),'shops':shopData});}if(mounted)setState((){memberships=r;selected=r.length==1?r.first['shop_id'] as String:null;error=null;});}catch(e){if(mounted)setState(()=>error='$e');}}
 Future<void> setup(bool join) async{final d=await editFields(context,join?'Join a shop':'Create your shop',join?[const Field('code','Invitation code')]:[const Field('shop','Shop name'),Field('name','Your name',(api.auth.currentUser?.userMetadata?['display_name']??'').toString()),const Field('currency','Currency','AFN'),const Field('unit','Measurement unit','in',['in','cm'])]);if(d==null||!mounted)return;setState(()=>busy=true);try{if(join){await api.rpc('accept_invite',params:{'code':d['code']});await load();}else{final id=await api.rpc('v03_create_shop',params:{'n':d['shop'],'person':d['name'],'currency_code':d['currency']!.toUpperCase(),'measurement_unit':d['unit']});await load();if(mounted)setState(()=>selected=id.toString());}}catch(e){if(mounted)showError(context,e);}finally{if(mounted)setState(()=>busy=false);}}
 @override Widget build(BuildContext context){if(selected!=null&&memberships!=null){final r=memberships!.where((m)=>m['shop_id']==selected).firstOrNull;if(r!=null)return Workspace(key:ValueKey(selected),member:r,onSwitch:()=>setState(()=>selected=null));}return Scaffold(appBar:AppBar(title:const Row(children:[DotTailorLogo(compact:true),SizedBox(width:10),Expanded(child:Tr('Your shops',overflow:TextOverflow.ellipsis))]),actions:[const LanguageMenu(),IconButton(onPressed:()=>api.auth.signOut(),icon:const Icon(Icons.logout))]),body:ListView(padding:const EdgeInsets.all(20),children:[if(defaultTargetPlatform==TargetPlatform.windows)const LocalEntry() else OutlinedButton.icon(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const DesktopOrders())),icon:const Icon(Icons.desktop_windows),label:const Tr('Desktop orders')),if(error!=null)...[Text(localError(LanguageScope.of(context),error!)),TextButton(onPressed:load,child:const Tr('Retry'))]else if(memberships==null)const Center(child:CircularProgressIndicator())else ...[for(final m in memberships!)Card(child:ListTile(title:Text('${m['shops']['name']}'),subtitle:Tr(defaultTargetPlatform==TargetPlatform.windows&&m['role']=='owner'?'Shop operator':val(m,'role')),onTap:()=>setState(()=>selected=m['shop_id'] as String))),FilledButton(onPressed:busy?null:()=>setup(false),child:const Tr('Create shop')),if(defaultTargetPlatform!=TargetPlatform.windows)OutlinedButton(onPressed:busy?null:()=>setup(true),child:const Tr('Join with invitation'))]]));}}
class Field{final String key,label,value;final List<String>? options;final bool required;const Field(this.key,this.label,[this.value='',this.options,this.required=true]);}
// Wait for dismissal animations before starting another dialog or rebuilding the workspace.
Future<T?> stableDialog<T>(BuildContext context, WidgetBuilder builder) async {
  if (!context.mounted) return null;
  FocusManager.instance.primaryFocus?.unfocus();
  final navigator = Navigator.of(context, rootNavigator: true);
  final route = DialogRoute<T>(context: context, builder: builder,
    themes: InheritedTheme.capture(from: context, to: navigator.context));
  final result = await navigator.push<T>(route);
  await route.completed;
  return result;
}

Future<Map<String,String>?> editFields(BuildContext context,String title,List<Field> fields) =>
  stableDialog<Map<String,String>>(context, (_) => _FieldsDialog(title: title, fields: fields));

class _FieldsDialog extends StatefulWidget {
  final String title;
  final List<Field> fields;
  const _FieldsDialog({required this.title, required this.fields});
  @override State<_FieldsDialog> createState() => _FieldsDialogState();
}

class _FieldsDialogState extends State<_FieldsDialog> {
  final form = GlobalKey<FormState>();
  late final Map<String, TextEditingController> controllers;
  bool closing = false;
  @override void initState() {
    super.initState();
    controllers = {for (final f in widget.fields)
      f.key: TextEditingController(text: f.options != null && !f.options!.contains(f.value) ? f.options!.first : f.value)};
  }
  @override void dispose() {
    for (final controller in controllers.values) { controller.dispose(); }
    super.dispose();
  }
  void close(bool save) {
    if (closing || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
    if (save && !(form.currentState?.validate() ?? false)) return;
    closing = true;
    FocusScope.of(context).unfocus();
    Navigator.of(context).pop(save ? {for (final e in controllers.entries) e.key: e.value.text.trim()} : null);
  }
  @override Widget build(BuildContext context) => AlertDialog(
    title: Tr(widget.title),
    content: Form(key: form, child: SizedBox(width: 420, child: SingleChildScrollView(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        for (final f in widget.fields) Padding(padding: const EdgeInsets.only(bottom: 12),
          child: f.options == null ? TextFormField(
            controller: controllers[f.key],
            keyboardType:f.key=='phone'?TextInputType.phone:f.key=='amount'?const TextInputType.numberWithOptions(decimal:true):null,
            textDirection:['phone','amount','code'].contains(f.key)?TextDirection.ltr:null,
            decoration: InputDecoration(labelText: tr(context,f.label)),
            validator: (v) {
              final value=(v??'').trim();
              if(f.required && value.isEmpty)return tr(context,'Required');
              if(f.key=='phone' && f.required){
                final number=normalizeOrderNumber(value).replaceAll(RegExp(r'[\s()\-]'),'');
                if(!RegExp(r'^\+?[0-9]+$').hasMatch(number))return tr(context,'Enter a phone number');
              }
              if(f.key=='amount' && (parseOrderAmount(value)??0)<=0)return tr(context,'Use a positive number');
              return null;
            },
          ) : DropdownButtonFormField<String>(
            initialValue: controllers[f.key]!.text,
            isExpanded: true,
            decoration: InputDecoration(labelText: tr(context,f.label)),
            items: f.options!.map((v) => DropdownMenuItem(value: v, child: Tr(v))).toList(),
            onChanged: (v) => controllers[f.key]!.text = v ?? '',
          )),
      ]),
    ))),
    actions: [
      TextButton(onPressed: () => close(false), child: const Tr('Cancel')),
      FilledButton(onPressed: () => close(true), child: const Tr('Save')),
    ],
  );
}
void showError(BuildContext c,Object error){if(c.mounted)ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text(localError(LanguageScope.of(c),'$error'))));}

String productionMeasure(dynamic value,String unit){
 final number=value is num?value:num.tryParse('$value');
 if(number==null||!number.isFinite||number<0||unit!='in')return '$value';
 final eighth=(number*8).round();
 if((number*8-eighth).abs()>0.0000001)return '$value';
 const suffix=['','⅛','¼','⅜','½','⅝','¾','⅞'];
 final whole=eighth~/8;
 return eighth%8==0?'$whole':'${whole==0?'':whole.toString()}${suffix[eighth%8]}';
}
// The stored stages remain available to older clients.
String shopStatus(RowData order) {
  switch (order['status']) {
    case 'Assigned':
    case 'Cutting':
    case 'Stitching':
    case 'Trouser stitching':
    case 'Finishing':
    case 'Quality check':
      return 'In progress';
    case 'Ready':
      return order['contacted_at'] == null ? 'Completed' : 'Awaiting collection';
    default:
      return val(order, 'status');
  }
}

Map<String,String> shopActions(RowData order, {required bool worker,required bool owner,required bool canAssign,required bool unpaid}) {
  final status=shopStatus(order);
  final single=order['simple']==true;
  final open=single && (status=='New'||status=='In progress');
  return {
    if(open && (!worker || !['New','Quality check'].contains(order['status']))) 'complete':'Complete order',
    if(!worker && open && canAssign && order['status']!='Quality check') 'assign':'Assign',
    if(owner && unpaid && status!='Cancelled') 'pay':'Payment',
    if(!worker && status=='Completed') 'contact':'Contact customer',
    if(owner && single && order['status']=='Ready') 'deliver':'Mark delivered',
  };
}

class ProductionCard extends StatefulWidget{
 final RowData order; final Map<String,String> actions;
 final String? next,customer,employee,total,balance;
 final bool contactRecorded;
 const ProductionCard({super.key,required this.order,required this.actions,this.next,this.customer,this.employee,this.total,this.balance,this.contactRecorded=false});
 @override State<ProductionCard> createState()=>_ProductionCardState();
}
class _ProductionCardState extends State<ProductionCard>{
 final checked=<int>{};bool closing=false;
 static const inspection=[
 ['Measurements checked','اندازې وکتل شوې','اندازه‌ها بررسی شدند'],
 ['Collar matches selected design','کالر له ټاکلي ډیزاین سره سم دی','یخن مطابق طرح انتخابی است'],
 ['Sleeves and cuffs checked','استین او کف وکتل شول','آستین و کف بررسی شدند'],
 ['Pockets and placket checked','جېبونه او پټۍ وکتل شول','جیب‌ها و پټی بررسی شدند'],
 ['Stitching quality checked','د ګنډلو کیفیت وکتل شو','کیفیت دوخت بررسی شد'],
 ['Garments finished and clean','جامې بشپړې او پاکې دي','لباس‌ها تکمیل و پاک هستند'],
 ['Buttons checked','تڼۍ وکتل شوې','دکمه‌ها بررسی شدند'],
 ['Garments ironed','جامې اوتو شوې دي','لباس‌ها اتو شده‌اند'],
 ['Garments packed','جامې په پاکټ کې بندې شوې دي','لباس‌ها بسته‌بندی شده‌اند'],
 ];
 int get language=>styleLanguage(LanguageScope.of(context));
 String local(String en,String ps,String fa)=>[en,ps,fa][language];
 bool get approving=>widget.actions.containsKey('next')&&widget.next=='Ready';
 void choose(String action){if(closing||(action=='next'&&approving&&checked.length!=inspection.length))return;closing=true;Navigator.pop(context,action);}
 Widget pair(String label,String value)=>Padding(padding:const EdgeInsets.symmetric(vertical:4),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[Expanded(child:Tr(label,style:Theme.of(context).textTheme.bodySmall)),Flexible(child:Text(value,textAlign:TextAlign.end))]));
 String actionLabel(String key)=>key=='contact'?local('Contact customer','مشتري سره اړیکه ونیسئ','با مشتری تماس بگیرید'):key=='next'&&widget.next=='Quality check'?local('Complete stitching','جوړه وګنډل شوه','دوخت لباس تکمیل شد'):key=='next'&&widget.next!='Ready'?'${tr(context,'Move to')} ${tr(context,widget.next??'')}':tr(context,widget.actions[key]??key);
 @override Widget build(BuildContext context){
 final o=widget.order,lang=LanguageScope.of(context);
 final raw=o['snapshot'];final snap=raw is Map?raw:null;final stored=snap?['values'];
 final values=stored is Map?Map<String,dynamic>.from(stored):<String,dynamic>{};
 final unit=(snap?['unit']??'').toString();
 final keys=<String>[for(final i in quickMeasurements)if(values.containsKey(tailorFields[i][0]))tailorFields[i][0],for(final k in values.keys)if(!quickMeasurements.any((i)=>tailorFields[i][0]==k))k];
 final savedDesign=StyleNote.decode(val(o,'notes'));final design=StyleNote(savedDesign.notes,Map<String,String>.of(savedDesign.preferences)..remove('card_pattern'));final c=Theme.of(context).colorScheme;
 final desktop=defaultTargetPlatform==TargetPlatform.windows&&widget.actions.containsKey('sheet');
 final primary=[ 'cut',if(desktop&&o['employee_id']==null)'assign','complete','contact','deliver','next'].where(widget.actions.containsKey).firstOrNull;
 return Scaffold(appBar:AppBar(title:Text(local('Production card','د ګنډلو کارت','کارت خیاطی')),actions:const [LanguageMenu()]),
 body:ListView(padding:const EdgeInsets.fromLTRB(16,12,16,24),children:[
 Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
 Row(children:[Expanded(child:Text('#${o['number']}',style:Theme.of(context).textTheme.headlineSmall)),Flexible(child:Chip(label:Tr(shopStatus(o))))]),
 Text(tr(context,val(o,'garment')),style:Theme.of(context).textTheme.titleLarge),
 const SizedBox(height:8),pair('Quantity',val(o,'quantity')),pair('Due',val(o,'due_date')),
 if(val(o,'fabric').isNotEmpty)pair('Fabric provider',tr(context,val(o,'fabric'))),
 if(widget.customer!=null)pair('Customer',widget.customer!),if(widget.employee!=null)pair('Employee',widget.employee!),
 if(widget.total!=null)...[const Divider(),pair('Total price',widget.total!),pair('Balance',widget.balance??'')],
 if(widget.contactRecorded)const Tr('Customer contact recorded'),
 ]))),
 const SizedBox(height:16),
 Row(children:[Expanded(child:Tr('Measurements',style:Theme.of(context).textTheme.titleLarge)),if(unit.isNotEmpty)Tr(unit)]),const SizedBox(height:8),
 if(values.isEmpty)const Card(child:Padding(padding:EdgeInsets.all(16),child:Tr('No measurements')))else
 LayoutBuilder(builder:(context,limits){final count=limits.maxWidth>=600?4:limits.maxWidth>=320?3:2;final width=(limits.maxWidth-(count-1)*8)/count;return Wrap(spacing:8,runSpacing:8,children:[
 for(final k in keys)SizedBox(width:width,child:Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:c.surfaceContainerLow,borderRadius:BorderRadius.circular(14),border:Border.all(color:c.outlineVariant)),child:Column(children:[
 Text(measurementLabel(lang,k),textAlign:TextAlign.center,style:Theme.of(context).textTheme.bodyMedium),const SizedBox(height:6),
 Text(productionMeasure(values[k],unit),textDirection:TextDirection.ltr,textAlign:TextAlign.center,style:Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight:FontWeight.w800)), 
 ]))),
 ]);}),
 const SizedBox(height:16),
 if(design.preferences.isNotEmpty)Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[Text(local('Selected designs','ټاکل شوي ډیزاینونه','طرح‌های انتخاب شده'),style:Theme.of(context).textTheme.titleLarge),const SizedBox(height:8),for(final f in styleFields.where((f)=>f.choices.containsKey(design.preferences[f.key])))Padding(key:ValueKey('style:${f.key}:${design.preferences[f.key]}'),padding:const EdgeInsets.symmetric(vertical:4),child:Row(children:[SizedBox(width:56,height:44,child:CustomPaint(painter:StyleSketch(f.key,design.preferences[f.key]!,c.primary))),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(f.labels[language],style:Theme.of(context).textTheme.bodySmall?.copyWith(color:c.onSurfaceVariant)),Text(f.choices[design.preferences[f.key]]![language],style:Theme.of(context).textTheme.titleMedium?.copyWith(color:c.primary,fontWeight:FontWeight.w700))])),Icon(Icons.check_circle_outline,color:c.primary,size:20)]))])))else Card(child:Padding(padding:const EdgeInsets.all(16),child:Text(local('No design options saved','ډیزاین نه دی ټاکل شوی','طرح انتخاب نشده است')))),
 if(design.notes.isNotEmpty)Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Tr('Instructions'),const SizedBox(height:8),Text(design.notes)]))),
 if(o['simple']!=true)const Tr('Multiple production jobs: this pilot shows a summary only.')else if(widget.next!=null)ProductionProgress(status:val(o,'status')),
 if(approving)Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
 Text(local('Quality inspection','د کیفیت کتنه','بررسی کیفیت'),style:Theme.of(context).textTheme.titleLarge),
 Text('${checked.length}/${inspection.length}'),
 const SizedBox(height:8),LinearProgressIndicator(value:checked.length/inspection.length),
 const SizedBox(height:8),
 Text(local('Check each item before approval. Checks are not stored separately in this pilot.','تر تایید مخکې هر توکی وګورئ. په دې ازمایښتي نسخه کې نښې جلا نه ثبتېږي.','پیش از تأیید هر مورد را بررسی کنید. در این نسخه آزمایشی تیک‌ها جداگانه ذخیره نمی‌شوند.')),
 
 for(var i=0;i<inspection.length;i++)CheckboxListTile(contentPadding:EdgeInsets.zero,value:checked.contains(i),title:Text(inspection[i][language]),onChanged:(v)=>setState((){if(v==true){checked.add(i);}else{checked.remove(i);}})),
 ]))),
 if(!desktop)for(final key in widget.actions.keys.where((k)=>k!=primary))Padding(padding:const EdgeInsets.only(top:8),child:OutlinedButton(onPressed:closing?null:()=>choose(key),child:Text(actionLabel(key)))),
 ]),bottomNavigationBar:desktop?SafeArea(child:Material(color:c.surfaceContainerLow,child:Padding(
 padding:const EdgeInsets.all(14),child:Wrap(alignment:WrapAlignment.end,spacing:10,runSpacing:8,children:[
 for(final k in widget.actions.keys.where((k)=>k!=primary))
 OutlinedButton.icon(icon:Icon(['sheet','receipt'].contains(k)?Icons.print_outlined:Icons.arrow_forward_rounded),onPressed:closing?null:()=>choose(k),label:Text(actionLabel(k))),
 if(primary!=null)FilledButton(onPressed:closing?null:()=>choose(primary),child:Text(actionLabel(primary))),
 ])))):primary==null?null:SafeArea(child:Padding(padding:const EdgeInsets.all(12),child:FilledButton(onPressed:closing||(approving&&checked.length!=inspection.length)?null:()=>choose(primary),child:Text(actionLabel(primary))))));
 }
}


class TailorSettings extends StatefulWidget{
 final String shopName,currency,unit,accountName,email,role;
 final bool canEditShop;
 final Future<void> Function(String,String) onSaveShop;
 final bool local;
 const TailorSettings({super.key,this.local=false,required this.shopName,required this.currency,required this.unit,required this.accountName,required this.email,required this.role,required this.canEditShop,required this.onSaveShop});
 @override State<TailorSettings> createState()=>_TailorSettingsState();
}
class _TailorSettingsState extends State<TailorSettings>{
 late String shopName=widget.shopName,unit=widget.unit;
 bool saving=false;
 Widget heading(String label)=>Padding(padding:const EdgeInsets.only(top:18,bottom:8),child:Tr(label,style:Theme.of(context).textTheme.titleMedium));
 Future<void> editShop()async{
  if(saving||!widget.canEditShop)return;
  final d=await editFields(context,'Edit shop details',[Field('name','Shop name',shopName),Field('unit','Default measurement unit',unit,['in','cm'])]);
  if(d==null||!mounted)return;
  setState(()=>saving=true);
  try{await widget.onSaveShop(d['name']!,d['unit']!);if(mounted){setState((){shopName=d['name']!;unit=d['unit']!;});ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Tr('Shop settings saved')));}}
  catch(e){if(mounted)showError(context,e);}
  finally{if(mounted)setState(()=>saving=false);}
 }
 Future<void> logout()async{
  final yes=await stableDialog<bool>(context,(ctx)=>AlertDialog(title:const Tr('Sign out of this account?'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Tr('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Tr('Sign out'))]));
  if(yes==true&&mounted)Navigator.pop(context,'logout');
 }
 @override Widget build(BuildContext context){
  final lang=LanguageScope.of(context);
  return Scaffold(appBar:AppBar(title:const Tr('Settings')),body:ListView(padding:const EdgeInsets.all(16),children:[
   Card(child:Padding(padding:const EdgeInsets.all(16),child:Row(children:[const CircleAvatar(child:Icon(Icons.person_outline)),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(widget.accountName,style:Theme.of(context).textTheme.titleLarge),Tr(defaultTargetPlatform==TargetPlatform.windows&&widget.role=="owner"?"Shop operator":widget.role),if(widget.email.isNotEmpty)Text(widget.email,textDirection:TextDirection.ltr,overflow:TextOverflow.ellipsis)]))]))),
   heading('App language'),
   Card(child:Column(children:[for(final item in const [('ps','پښتو'),('fa','دری'),('en','English')])ListTile(key:ValueKey('language:${item.$1}'),title:Text(item.$2),trailing:Icon(lang==item.$1?Icons.check_circle:Icons.radio_button_unchecked,color:lang==item.$1?Theme.of(context).colorScheme.primary:null),onTap:()=>setLanguage(item.$1))])),
   heading('Appearance'),
   ValueListenableBuilder<ThemeMode>(valueListenable:appTheme,builder:(context,mode,_)=>Card(child:Column(children:[for(final item in const [(ThemeMode.system,'System default',Icons.brightness_auto),(ThemeMode.light,'Light',Icons.light_mode_outlined),(ThemeMode.dark,'Dark',Icons.dark_mode_outlined)])ListTile(key:ValueKey('theme:${item.$1.name}'),leading:Icon(item.$3),title:Tr(item.$2),trailing:Icon(mode==item.$1?Icons.check_circle:Icons.radio_button_unchecked,color:mode==item.$1?Theme.of(context).colorScheme.primary:null),onTap:()=>setAppTheme(item.$1))]))),
   const Padding(padding:EdgeInsets.all(8),child:Tr('Settings saved on this device')),
   heading('Shop details'),
   Card(child:Column(children:[
    ListTile(leading:const Icon(Icons.storefront),title:const Tr('Shop name'),subtitle:Text(shopName)),
    ListTile(leading:const Icon(Icons.payments_outlined),title:const Tr('Currency'),subtitle:Text(widget.currency)),
    ListTile(leading:const Icon(Icons.straighten),title:const Tr('Default measurement unit'),subtitle:Tr(unit)),
    if(widget.canEditShop)Padding(padding:const EdgeInsets.all(12),child:OutlinedButton.icon(onPressed:saving?null:editShop,icon:const Icon(Icons.edit_outlined),label:const Tr('Edit shop details'))),
    const Padding(padding:EdgeInsets.all(12),child:Tr('Existing measurements keep their recorded units.')),
   ])),
   heading('Account'),
   Card(child:Column(children:[ListTile(leading:const Icon(Icons.swap_horiz),title:const Tr('Switch shop'),onTap:saving?null:()=>Navigator.pop(context,'switch')),if(!widget.local)ListTile(leading:const Icon(Icons.logout),title:const Tr('Sign out'),onTap:saving?null:logout)])),
   heading('About Dot Tailor'),
   Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(children:[const DotTailorLogo(),const SizedBox(height:12),const DotAcademyFooter(),const SizedBox(height:6),Text('${tr(context,'Version')} 0.7.7-pilot'),Tr(widget.local?_localNotice:'Your records are stored online.')]))),
  ]));
 }
}

class Workspace extends StatefulWidget{final SupabaseClient? client;final RowData member;final VoidCallback onSwitch;final LocalShop? local;const Workspace({super.key,this.local,this.client,required this.member,required this.onSwitch});@override State<Workspace> createState()=>_WorkspaceState();}
class _WorkspaceState extends State<Workspace>{
 LocalShop? get local=>widget.local;
 SupabaseClient get api=>widget.client??Supabase.instance.client;
 int tab=0;bool busy=true;String? error;String search='';List<RowData> customers=[],employees=[],orders=[],payments=[];bool get desk=>defaultTargetPlatform==TargetPlatform.windows&&!worker;
 Map<String,RowData> jobs={};

 // Read only when Reports opens. A failed history read must not show false zeroes.
 Future<List<RowData>>? reportRows;
 Future<List<RowData>> loadReports() async {
   if(local!=null)return attachReportHistory(orders,local!.items);
   final items=<RowData>[];
   const size=400;
   for(int offset=0;;offset+=size){
     final page=rows(await api.from('order_items')
       .select('order_id,jobs(state,due_date,employee_id,job_history(state,employee_id,changed_at))')
       .eq('shop_id',shop).eq('cancelled',false)
       .order('id').range(offset,offset+size-1));
     items.addAll(page);
     if(page.length<size)break;
   }
   return attachReportHistory(orders,items);
 }
 DateTime? lastLoaded;
 RowData? jobFor(RowData order)=>order['simple']==true?jobs[order['id']]:null;
 String get shop=>widget.member['shop_id'] as String;String get role=>widget.member['role'] as String;bool get owner=>role=='owner';bool get worker=>role=='employee';RowData? loadedSettings;RowData get settings=>loadedSettings??Map<String,dynamic>.from(widget.member['shops'] as Map);String fmt(dynamic n)=>'${settings['currency']} ${money(n).toStringAsFixed(2)}';@override void initState(){super.initState();refresh();}
 Future<List<RowData>> fetch(String table)=>api.from(table).select().eq('shop_id',shop).then(rows);
 Future<void> refresh() async{reportRows=null;if(mounted)setState((){busy=true;error=null;});try{
 final db=local;
 if(db!=null){
   loadedSettings=db.shop!;
   customers=db.list('customers').map((c)=><String,dynamic>{...c,'name':c['full_name']}).toList();
   employees=db.list('employees');
   orders=db.list('orders');
   payments=db.list('payments');
   jobs=desktopJobs(db.items);
   lastLoaded=DateTime.now();
   if(mounted)setState(()=>busy=false);
   return;
 }
 final latest=await api.from('shops').select('name,currency,unit').eq('id',shop).maybeSingle();if(latest!=null)loadedSettings=Map<String,dynamic>.from(latest);if(worker){orders=rows(await api.rpc('v03_worker_jobs',params:{'s':shop}));}else{customers=(await fetch('customers')).map((c)=>{...c,'name':c['full_name']}).toList();employees=await fetch('employees');orders=rows(await api.rpc('v03_orders',params:{'s':shop}));payments=owner?await fetch('payments'):[];
 if(desk){
   final items=rows(await api.from('order_items').select('order_id,jobs(id,state,stage,due_date,employee_id)').eq('shop_id',shop).eq('cancelled',false));
   jobs=desktopJobs(items);
    lastLoaded=DateTime.now();
 }}if(mounted)setState(()=>busy=false);}catch(e){if(mounted)setState((){error='$e';busy=false;});}}
 Future<void> action(Future<void> Function() work) async{if(busy||!mounted)return;setState(()=>busy=true);try{await work();await refresh();}catch(e){if(mounted){setState(()=>busy=false);showError(context,e);}}}
 RowData? find(List<RowData> data,dynamic id)=>data.where((r)=>r['id']==id).firstOrNull;String customerName(RowData o)=>find(customers,o['customer_id'])?['name']?.toString()??'Customer';String employeeName(RowData o)=>find(employees,o['employee_id'])?['name']?.toString()??'Unassigned';num received(RowData o)=>payments.where((p)=>p['order_id']==o['id']).fold<num>(0,(a,p)=>a+money(p['amount']));num remaining(RowData o)=>money(o['price'])-received(o);bool active(RowData o)=>!['Delivered','Cancelled'].contains(o['status']);

 Future<void> openSettings() async {
 final selected=await Navigator.of(context).push<String>(MaterialPageRoute(builder:(_)=>TailorSettings(
  shopName:val(settings,'name'),currency:val(settings,'currency'),unit:val(settings,'unit'),
  accountName:val(widget.member,'name'),local:local!=null,email:local!=null?'':api.auth.currentUser?.email??'',role:role,
  canEditShop:owner,
  onSaveShop:(name,unit)async{
    if(!owner)throw StateError('Not authorized');
    final updated=local!=null?local!.save('shop',{'name':name,'unit':unit},'local'):await api.from('shops').update({'name':name,'unit':unit}).eq('id',shop).select('name,currency,unit').single();
    if(mounted)setState(()=>loadedSettings=Map<String,dynamic>.from(updated));
  },
 )));
 if(!mounted)return;
 if(selected=='switch'){widget.onSwitch();}
 if(selected=='logout'){await api.auth.signOut();}
 }
 Future<RowData?> customerForm([RowData? c]) async {
   final d=await editFields(context,c==null?'Add customer':'Edit customer',[
     Field('name','Full name',c?['name']??''),
     Field('phone',c==null?'Phone':'Phone (optional)',c?['phone']??'',null,c==null),
     Field('notes','Notes',c?['notes']??'',null,false),
   ]);
   if(d==null||!mounted||busy)return null;
   final fields={'full_name':d['name'],'phone':d['phone'],'notes':d['notes']};
   if(c!=null){
     await action(()async{if(local!=null){local!.save('customers',fields,c['id']);return;}await api.from('customers').update(fields).eq('id',c['id']).eq('shop_id',shop);});
     return null;
   }
   try{
     setState(()=>busy=true);
     final row=local!=null?local!.save('customers',fields):await api.from('customers').insert({'shop_id':shop,...fields}).select('id,full_name,phone,notes').single();
     if(!mounted)return null;
     final created=<String,dynamic>{...row,'name':row['full_name']};
     setState((){
       customers=[...customers,created];
       busy=false;
       if(tab==2)search='';
     });
     await addMeasure(created,const []);
     return created;
   }catch(e){
     if(mounted){setState(()=>busy=false);showError(context,e);}
     return null;
   }
 }
 Future<List<RowData>> measurements(RowData c)=>local!=null?Future.value(local!.measurements(c['id'])):api.rpc('v03_measurements',params:{'s':shop,'c':c['id']}).then(rows);
 Future<void> addMeasure(RowData c,List<RowData> existing) async {
   final latest=existing.firstOrNull;
   await openFitting(c,(latest?['garment']??'Perahan Tunban').toString(),
     (latest?['unit']??settings['unit']).toString(),(latest?['notes']??'').toString(),
     (latest?['values'] as Map?)??{});
 }
 Future<RowData?> openFitting(RowData customer,String garment,String unit,String notes,Map values) async {
   final route=MaterialPageRoute<RowData>(builder:(_)=>MeasurementStudio(
     customer:val(customer,'name'),unit:unit,garment:garment,notes:notes,old:values,
     onSave:(result)async{
       final id=local!=null?local!.save('measurements',{...result,'customer_id':customer['id'],'unit':unit})['id']:await api.rpc('v03_save_measurement',params:{'s':shop,'c':customer['id'],'g':result['garment'],'u':unit,'v':result['values'],'n':result['notes']});
       return {...result,'id':id,'unit':unit,'created_at':DateTime.now().toIso8601String()};
     }));
   final result=await Navigator.of(context).push(route);
   await route.completed;
   return result;
 }
 Future<void> customerDetail(RowData c) async {
   try {
     final records=await measurements(c);
     if(!mounted)return;
     final route=MaterialPageRoute<String>(builder:(_)=>CustomerRecords(
       customer:c,records:records,canOrder:owner&&c["archived"]!=true,
       orders:orders.where((o)=>o['customer_id']==c['id']).toList(),
     ));
     final choice=await Navigator.of(context).push(route);
     await route.completed;
     if(!mounted)return;
     if(choice=='edit')await customerForm(c);
     if(choice=='order'&&owner)await startCustomerOrder(c);
     if(choice=='measure')await addMeasure(c,records);
   } catch(e){if(mounted)showError(context,e);}
 }
 Future<void> employeeForm([RowData? e]) async{final d=await editFields(context,e==null?'Add employee':'Edit employee',[Field('name','Name',e?['name']??''),Field('phone','Phone',e?['phone']??'',null,false),Field('role_name','Role',e?['role_name']??'Tailor')]);if(d==null||!mounted)return;await action(()async{final r=d;if(local!=null){local!.save('employees',r,e?['id']);return;}if(e==null){await api.from('employees').insert({'shop_id':shop,...r});}else{await api.from('employees').update(r).eq('shop_id',shop).eq('id',e['id']);}});}
 Future<void> invite(RowData e) async{try{final token=await api.rpc('create_invite',params:{'emp':e['id']});if(!mounted)return;await stableDialog<void>(context,(ctx)=>AlertDialog(title:const Tr('Invitation · valid 24 hours'),content:SelectableText('$token'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Tr('Close'))]));}catch(e){if(mounted)showError(context,e);}}
 Future<RowData?> pick(String title,List<RowData> list,String Function(RowData) label) =>stableDialog<RowData>(context,(ctx)=>SimpleDialog(title:Tr(title),children:[for(final r in list)SimpleDialogOption(onPressed:()=>Navigator.pop(ctx,r),child:Tr(label(r))),if(list.isEmpty)const Padding(padding:EdgeInsets.all(20),child:Tr('No records available'))]));
 Future<void> orderForm() async {
 final route=MaterialPageRoute<RowData>(builder:(_)=>OrderCustomerPage(
 customers:()=>customers.where((c)=>c['archived']!=true).toList(),
 onAdd:()=>customerForm()));
 final c=await Navigator.of(context).push(route);await route.completed;
 if(c==null||!mounted)return;
 await startCustomerOrder(c);
 }
 Future<void> startCustomerOrder(RowData c) async {
 if(!owner||c['archived']==true)return;
 try{
 final m=await measurements(c);if(!mounted)return;
 final requestId=const Uuid().v4();
 final route=MaterialPageRoute<RowData>(builder:(_)=>OrderEditor(
   customer:val(c,'name'),currency:val(settings,'currency'),measurements:m,
   onMeasure:(g,u,n,v)=>openFitting(c,g,u,n,v),defaultUnit:val(settings,'unit'),
   employees:employees.where((e)=>e['active']==true).toList(),
   onSave:(payload)async{
     if(local!=null){local!.createOrder(requestId,c['id'],payload);return;}
     await api.rpc('v03_create_order',params:{'s':shop,'c':c['id'],...payload,'request_id':requestId});
   }));
 final d=await Navigator.of(context).push(route);
 await route.completed;
 if(d!=null&&mounted)await refresh();
 }catch(e){if(mounted)showError(context,e);}
 }
 Future<void> orderDetail(RowData o) async {
 final controls=shopActions(o,worker:worker,owner:owner,canAssign:employees.any((e)=>e['active']==true),unpaid:owner&&remaining(o)>0);
 if(desk){
   desktopControls(o,jobFor(o),controls,owner);
 }
 final route=MaterialPageRoute<String>(builder:(_)=>ProductionCard(order:o,actions:controls,customer:worker?null:customerName(o),employee:worker?null:employeeName(o),total:owner?fmt(o['price']):null,balance:owner?fmt(remaining(o)):null,contactRecorded:!worker&&o['contacted_at']!=null));
 final choice=await Navigator.of(context).push(route);await route.completed;
 if(choice==null||!mounted)return;
 if(desk && ['cut','assign','sheet','receipt'].contains(choice)){
   await deskAction(o,choice);
   return;
 }
 if(choice=='assign'){final e=await pick('Select employee',employees.where((e)=>e['active']==true).toList(),(r)=>val(r,'name'));if(e!=null&&mounted)await action(()async{await api.rpc('v03_assign',params:{'s':shop,'o':o['id'],'e':e['id']});});}else if(choice=='pay'){final d=await editFields(context,'Record payment',[Field('amount','Amount',remaining(o).toStringAsFixed(2)),const Field('method','Payment method','Cash',['Cash','Transfer','Other'])]);if(d!=null&&mounted){final amount=parseOrderAmount(d['amount']??'');if(amount==null||amount<=0||amount>remaining(o)){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Tr('Enter an amount above zero up to the balance.')));return;}final id=const Uuid().v4();await action(()async{if(local!=null){local!.payment(id,o['id'],amount,d['method']!);return;}await api.rpc('v03_payment',params:{'s':shop,'o':o['id'],'a':amount,'m':d['method'],'request_id':id});});}}else if(choice=='complete'){
   await action(()async{if(local!=null){local!.change(o['id'],'complete');return;}await api.rpc('simple_complete',params:{'s':shop,'o':o['id']});});
 }else if(choice=='contact'){
   final phone=find(customers,o['customer_id'])?['phone']?.toString().trim()??'';
   final contacted=await stableDialog<bool>(context,(ctx)=>AlertDialog(
     title:const Tr('Contact customer'),
     content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
       Text(customerName(o)),
       if(phone.isEmpty)const Tr('No phone recorded') else SelectableText(phone,textDirection:TextDirection.ltr,style:Theme.of(ctx).textTheme.titleLarge),
       const SizedBox(height:12),const Tr('Confirm contact manually'),
     ]),
     actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Tr('Cancel')),
       FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Tr('Customer notified'))],
   ));
   if(contacted==true&&mounted)await action(()async{if(local!=null){local!.change(o['id'],'contact');return;}await api.rpc('v03_contact',params:{'s':shop,'o':o['id']});});
 }else if(choice=='deliver'){
   await action(()async{if(local!=null){local!.change(o['id'],'deliver');return;}await api.rpc('v03_advance',params:{'s':shop,'o':o['id'],'n':'Delivered'});});
 }
 }

 void filterDesk(String filter)=>setState((){if(tab!=1)search='';tab=1;orderFilter=filter;});
 String orderFilter='All';
 void goTo(int index) {
   FocusManager.instance.primaryFocus?.unfocus();
   setState(() { tab=index; search=''; orderFilter='All'; });
 }

 Widget heading(String title,String subtitle) => Padding(
   padding: const EdgeInsets.only(bottom:16),
   child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
     Tr(title, style:Theme.of(context).textTheme.headlineMedium),
     const SizedBox(height:4),
     Tr(subtitle,style:TextStyle(color:Theme.of(context).colorScheme.onSurfaceVariant)),
   ]),
 );

 Widget section(String title,{VoidCallback? viewAll}) => Padding(
   padding:const EdgeInsets.only(top:20,bottom:8),
   child:Row(children:[Expanded(child:Tr(title,style:Theme.of(context).textTheme.titleLarge)),
     if(viewAll!=null)TextButton(onPressed:viewAll,child:const Tr('View all'))]),
 );

 Widget emptyState(IconData icon,String title,String description,{String? actionLabel,VoidCallback? onAction}) {
   final c=Theme.of(context).colorScheme;
   return Card(child:Padding(padding:const EdgeInsets.symmetric(vertical:28,horizontal:18),
     child:Column(children:[
       CircleAvatar(radius:27,backgroundColor:c.primaryContainer,foregroundColor:c.onPrimaryContainer,child:Icon(icon,size:26)),
       const SizedBox(height:14),Tr(title,textAlign:TextAlign.center,style:Theme.of(context).textTheme.titleMedium),
       const SizedBox(height:5),Tr(description,textAlign:TextAlign.center,style:TextStyle(color:c.onSurfaceVariant)),
       if(actionLabel!=null&&onAction!=null)...[const SizedBox(height:12),OutlinedButton.icon(onPressed:onAction,icon:const Icon(Icons.add),label:Tr(actionLabel))],
     ])));
 }

 bool overdue(RowData o)=>active(o)&&o['status']!='Ready'&&val(o,'due_date').isNotEmpty&&val(o,'due_date').compareTo(dateNow())<0;
 Widget statusPill(String status) {
   final c=Theme.of(context).colorScheme;
   final Color bg; final Color fg;
   if(status=='Completed'||status=='Awaiting collection'||status=='Delivered'){bg=c.primaryContainer;fg=c.onPrimaryContainer;}
   else if(status=='Cancelled'||status=='Overdue'){bg=c.errorContainer;fg=c.onErrorContainer;}
   else if(status=='Quality check'||status=='On hold'){bg=c.tertiaryContainer;fg=c.onTertiaryContainer;}
   else{bg=c.secondaryContainer;fg=c.onSecondaryContainer;}
   return Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:5),
     decoration:BoxDecoration(color:bg,borderRadius:BorderRadius.circular(20)),
     child:Tr(status,style:TextStyle(color:fg,fontWeight:FontWeight.w600,fontSize:12)));
 }

 Widget orderTile(RowData o) {
   final c=Theme.of(context).colorScheme;
   return Card(child:InkWell(borderRadius:BorderRadius.circular(18),onTap:()=>orderDetail(o),
     child:Padding(padding:const EdgeInsets.all(15),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
       Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
         CircleAvatar(backgroundColor:c.primaryContainer,foregroundColor:c.onPrimaryContainer,child:const Icon(Icons.checkroom_outlined)),
         const SizedBox(width:12),
         Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
           Text(worker?tr(context,val(o,'garment')):customerName(o),style:Theme.of(context).textTheme.titleMedium),
           const SizedBox(height:3),
           Text('#${o['number']} · ${tr(context,val(o,'garment'))} × ${o['quantity']}',style:TextStyle(color:c.onSurfaceVariant)),
         ])),
         Icon(Directionality.of(context)==TextDirection.rtl?Icons.chevron_left:Icons.chevron_right,size:20),
       ]),
       const SizedBox(height:12),
       Wrap(spacing:8,runSpacing:8,crossAxisAlignment:WrapCrossAlignment.center,children:[
         statusPill(shopStatus(o)),if(overdue(o))statusPill('Overdue'),
         Text(val(o,'due_date').isEmpty?tr(context,'No due date'):'${tr(context,'Due')} ${o['due_date']}',style:TextStyle(color:c.onSurfaceVariant,fontSize:12)),
       ]),
       if(owner)...[const Divider(height:22),Row(children:[
         Expanded(child:Tr('Balance',style:TextStyle(color:c.onSurfaceVariant))),
         Flexible(child:Text(fmt(remaining(o)),textAlign:TextAlign.end,style:Theme.of(context).textTheme.titleMedium)),
       ])],
     ]))));
 }

 Widget searchBox(String hint)=>WorkspaceSearchField(
   key:ValueKey(tab), query:search, hint:tr(context,hint),
   onChanged:(s)=>setState(()=>search=s));

 Widget content() {
   final c=Theme.of(context).colorScheme;
   if(worker||tab==1){
     final list=orders.where((o){
       final matches=normalizeOrderNumber('#${o['number']} ${o['garment']} ${tr(context,val(o,'garment'))} ${worker?'':customerName(o)}').toLowerCase().contains(normalizeOrderNumber(search).toLowerCase());
       final filter=matchesWork(o,orderFilter,dateNow());
       return matches&&filter;
     }).toList();
     return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
       heading(worker?'My assigned jobs':'Orders',worker?'Manage your assigned production work':'Track garments from order to delivery'),
       searchBox('Search orders'),
       const SizedBox(height:12),
       SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[
         for(final filter in {if(orderFilter!='All')orderFilter,'All','Active','Due today','Overdue',if(!worker)'New','In progress','Completed',if(!worker)'Awaiting collection','Delivered'})
           Padding(padding:const EdgeInsetsDirectional.only(end:8),child:ChoiceChip(label:Tr(filter),
             selected:orderFilter==filter,onSelected:(_)=>setState(()=>orderFilter=filter))),
       ])),
       const SizedBox(height:12),Text('${list.length} ${tr(context,list.length==1?'record':'records')}',style:TextStyle(color:c.onSurfaceVariant)),
       if(list.isEmpty)emptyState(Icons.checkroom_outlined,orders.isEmpty?'No orders yet':'No matching orders',
         orders.isEmpty?(worker?'Assigned jobs will appear here.':'Create your first order to start tracking work.'):'Try another search or filter.',
         actionLabel:owner&&orders.isEmpty?'New order':null,onAction:owner&&orders.isEmpty?orderForm:null),
       for(final o in list.reversed)orderTile(o),
     ]);
   }
   if(tab==3){
     return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
       heading('Team','Manage your employees and assigned work'),
       if(employees.isEmpty)emptyState(Icons.badge_outlined,'No employees yet','Add your first employee to assign tailoring jobs.',
         actionLabel:owner?'Add employee':null,onAction:owner?()=>employeeForm():null),
       for(final e in employees)Card(child:ListTile(contentPadding:const EdgeInsets.symmetric(horizontal:16,vertical:8),
         leading:CircleAvatar(backgroundColor:c.secondaryContainer,foregroundColor:c.onSecondaryContainer,child:const Icon(Icons.person_outline)),
         title:Text(val(e,'name')),subtitle:Text('${tr(context,val(e,'role_name'))} · ${orders.where((o)=>o['employee_id']==e['id']&&active(o)).length} ${tr(context,'active jobs')}\n${tr(context,e['user_id']==null?'Managed by shop':'Connected account')}'),
         onTap:owner?()=>employeeForm(e):null,
         trailing:!desk&&owner&&e['user_id']==null?IconButton(tooltip:tr(context,'Invite employee'),onPressed:()=>invite(e),icon:const Icon(Icons.person_add_alt)):Icon(Directionality.of(context)==TextDirection.rtl?Icons.chevron_left:Icons.chevron_right))),
     ]);
   }
   if(tab==4)return FutureBuilder<List<RowData>>(
     future:reportRows??=loadReports(),
     builder:(_,snapshot){
       if(snapshot.hasError)return Column(children:[
         Text(localError(LanguageScope.of(context),snapshot.error.toString())),
         TextButton(onPressed:refresh,child:const Tr('Retry'))]);
       if(!snapshot.hasData)return const Center(child:CircularProgressIndicator());
       return ShopReports(orders:snapshot.data!,employees:employees,payments:owner?payments:null,currency:val(settings,'currency'));
     });
   return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
     ShopHome(name:val(widget.member,'name'),orders:orders,
       onFilter:(filter)=>setState((){tab=1;search='';orderFilter=filter;}),
       onOrder:owner?orderForm:null,onCustomer:()=>customerForm(),
       onEmployee:owner?()=>employeeForm():null),
     section('Recent orders',viewAll:()=>goTo(1)),
     if(orders.isEmpty)emptyState(Icons.checkroom_outlined,'No orders yet','Your recent tailoring orders will appear here.'),
     for(final o in orders.reversed.take(3))orderTile(o),
   ]);
 }
 @override Widget build(BuildContext context)=>Scaffold(appBar:PreferredSize(preferredSize:const Size.fromHeight(kToolbarHeight),child:Directionality(textDirection:TextDirection.ltr,child:AppBar(automaticallyImplyLeading:false,backgroundColor:desk?(Theme.of(context).brightness==Brightness.dark?const Color(0xff17232e):Colors.white):null,foregroundColor:desk?Theme.of(context).colorScheme.onSurface:null,surfaceTintColor:desk?Colors.transparent:null,shape:desk?Border(bottom:BorderSide(color:Theme.of(context).brightness==Brightness.dark?const Color(0xff2c3c49):const Color(0xffe0e6eb))):null,titleSpacing:desk?22:null,title:Row(children:[if(desk) const DotBrandLogo(product:'Tailor',width:137,height:37) else const DotTailorLogo(compact:true),const SizedBox(width:10),Expanded(child:Text(desk && MediaQuery.sizeOf(context).width>=960 ? tr(context,['Work desk','Orders','Customers','Team','Reports'][tab]) : '${settings['name']}',textAlign:TextAlign.center,textDirection:Directionality.of(context),maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(fontSize:16,fontWeight:FontWeight.w600,color:desk?Theme.of(context).colorScheme.onSurface:Colors.white)))]),actions:[if(local!=null)_MonitorChip(local!),IconButton(tooltip:tr(context,'Settings'),onPressed:busy?null:openSettings,icon:const Icon(Icons.settings_outlined)),IconButton(tooltip:tr(context,'Refresh'),onPressed:busy?null:refresh,icon:const Icon(Icons.refresh)),PopupMenuButton<String>(onSelected:(v)async{if(v=='monitor'){await Navigator.push(context,MaterialPageRoute(builder:(_)=>const DesktopOrders()));return;}if(v=='switch'){FocusManager.instance.primaryFocus?.unfocus();widget.onSwitch();}if(v=='logout'){FocusManager.instance.primaryFocus?.unfocus();await api.auth.signOut();}if(v=='feedback'){final d=await editFields(context,'Feedback',[const Field('message','Tell us what could be improved')]);if(d!=null&&mounted)await action(()async{await api.from('feedback').insert({'shop_id':shop,'message':d['message']});});}},itemBuilder:(_)=>[if(!desk&&local==null)const PopupMenuItem(value:'monitor',child:Tr('Desktop orders')),const PopupMenuItem(value:'switch',child:Tr('Switch shop')),if(local==null)...const [PopupMenuItem(value:'feedback',child:Tr('Feedback')),PopupMenuItem(value:'logout',child:Tr('Sign out'))]])]))),body:busy?const Center(child:CircularProgressIndicator()):error!=null?Center(child:Column(mainAxisSize:MainAxisSize.min,children:[Text(localError(LanguageScope.of(context),error!)),TextButton(onPressed:refresh,child:const Tr('Retry'))])):desk?desktopBody():RefreshIndicator(onRefresh:refresh,child:tab==2&&!worker
   ?CustomerDirectory(customers:customers,orders:orders,onOpen:customerDetail,
     onOrder:owner?startCustomerOrder:null)
   :ListView(key:ValueKey(tab),physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.fromLTRB(18,18,18,100),children:[Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:760),child:content()))])),floatingActionButton:desk||busy||worker||tab==0||tab==4||(!owner&&tab!=2)?null:FloatingActionButton.extended(onPressed:tab==2?()=>customerForm():tab==3?()=>employeeForm():orderForm,icon:const Icon(Icons.add),label:Tr(tab==2?'New customer':tab==3?'Employee':'Order')),bottomNavigationBar:worker||desk?null:NavigationBar(selectedIndex:tab,onDestinationSelected:goTo,labelBehavior:NavigationDestinationLabelBehavior.alwaysShow,destinations:[NavigationDestination(icon:const Icon(Icons.home_outlined),label:tr(context,'Home')),NavigationDestination(icon:const Icon(Icons.list_alt),label:tr(context,'Orders')),NavigationDestination(icon:const Icon(Icons.people_outline),label:tr(context,'Customers')),NavigationDestination(icon:const Icon(Icons.badge_outlined),label:tr(context,'Team')),NavigationDestination(icon:const Icon(Icons.bar_chart),label:tr(context,'Reports'))]));}


class OrderCustomerPage extends StatefulWidget {
 const OrderCustomerPage({super.key,required this.customers,required this.onAdd});
 final List<RowData> Function() customers;
 final Future<RowData?> Function() onAdd;
 @override State<OrderCustomerPage> createState()=>_OrderCustomerPageState();
}
class _OrderCustomerPageState extends State<OrderCustomerPage> {
 String query='';
 bool adding=false;
 String searchLabel(BuildContext context){
 final lang=LanguageScope.of(context);
 return lang=='ps'?'د مشتري نوم یا شمېره':lang=='fa'?'نام یا شماره مشتری':'Customer name or phone';
 }
 @override Widget build(BuildContext context){
 final customers=widget.customers();
 final list=customers.where((c)=>matchesCustomer(c,query)).toList();
 return Scaffold(
 appBar:AppBar(title:const Tr('New order')),
 body:SafeArea(child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:600),child:Padding(
 padding:const EdgeInsets.all(20),
 child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
 LinearProgressIndicator(value:0.25,borderRadius:BorderRadius.circular(8)),
 const SizedBox(height:24),
 Text(tr(context,'Select customer'),style:Theme.of(context).textTheme.headlineSmall),
 const SizedBox(height:16),
 WorkspaceSearchField(query:query,hint:searchLabel(context),onChanged:(v)=>setState(()=>query=v)),
 const SizedBox(height:12),
 OutlinedButton.icon(onPressed:adding?null:()async{
 setState(()=>adding=true);
 try{final created=await widget.onAdd();if(created!=null&&context.mounted&&ModalRoute.of(context)?.isCurrent==true)Navigator.pop(context,created);}finally{if(mounted)setState(()=>adding=false);}
 },icon:const Icon(Icons.person_add_outlined),label:const Tr('Add customer')),
 const SizedBox(height:12),
 Expanded(child:list.isEmpty?Center(child:Tr(customers.isEmpty?'Your customer list is empty':'No matching customers')):ListView.builder(
 itemCount:list.length,itemBuilder:(ctx,i){
 final c=list[i];
 return Card(child:ListTile(
 enabled:!adding,
 leading:const CircleAvatar(child:Icon(Icons.person_outline)),
 title:Text(val(c,'name')),
 subtitle:val(c,'phone').isEmpty?null:Text(val(c,'phone'),textDirection:TextDirection.ltr),
 trailing:Icon(Directionality.of(ctx)==TextDirection.rtl?Icons.chevron_left:Icons.chevron_right),
 onTap:adding?null:()=>Navigator.pop(context,c)));
 })),
 ]))))));
 }
}
