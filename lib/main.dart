import 'dart:async';
import 'brand_logo.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

const url = String.fromEnvironment('SUPABASE_URL');
const key = String.fromEnvironment('SUPABASE_KEY');
const stages = ['New','Assigned','Cutting','Stitching','Finishing','Quality check','Ready','Delivered'];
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
 if(url.isNotEmpty&&key.isNotEmpty) await Supabase.initialize(url:url,publishableKey:key);
 runApp(const DotTailor());
}
const dotNavy = Color(0xff172d3c);
const dotTeal = Color(0xff106e68);
const dotMint = Color(0xff25d6b3);
const dotPale = Color(0xffeaf5f2);

ThemeData dotTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final colors = ColorScheme.fromSeed(seedColor: dotTeal, brightness: brightness);
  final base = ThemeData(useMaterial3: true, colorScheme: colors);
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
    navigationBarTheme: NavigationBarThemeData(height: 72, elevation: 0,
      backgroundColor: colors.surface, indicatorColor: dark ? colors.secondaryContainer : dotPale),
    dialogTheme: DialogThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
    textTheme: base.textTheme.copyWith(
      headlineMedium: base.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
      titleLarge: base.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: base.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
  );
}

class DotTailor extends StatelessWidget {
 const DotTailor({super.key});
 @override Widget build(BuildContext context) => MaterialApp(
   title: 'Dot Tailor', debugShowCheckedModeBanner: false,
   theme: dotTheme(Brightness.light), darkTheme: dotTheme(Brightness.dark),
   home: url.isEmpty || key.isEmpty
     ? const Scaffold(body: Center(child: Padding(padding: EdgeInsets.all(24),
       child: Text('Dot Tailor needs a dedicated Supabase URL and publishable key. See README setup instructions.'))))
     : const AuthGate(),
 );
}

class AuthGate extends StatefulWidget {const AuthGate({super.key});@override State<AuthGate> createState()=>_AuthGateState();}
class _AuthGateState extends State<AuthGate>{StreamSubscription<AuthState>? sub;Session? session;@override void initState(){super.initState();session=api.auth.currentSession;sub=api.auth.onAuthStateChange.listen((e){if(!mounted)return;final changed=session?.user.id!=e.session?.user.id;session=e.session;if(changed){FocusManager.instance.primaryFocus?.unfocus();setState((){});}});}@override void dispose(){sub?.cancel();super.dispose();}@override Widget build(BuildContext context)=>session==null?const Login():ShopGate(key:ValueKey(session!.user.id));}
class Login extends StatefulWidget{const Login({super.key});@override State<Login> createState()=>_LoginState();}
class _LoginState extends State<Login> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool busy = false, register = false, showPassword = false;
  String error = '', notice = '';

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy) return;
    final address = email.text.trim();
    final secret = password.text;
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(address) ||
        (register ? secret.length < 10 : secret.isEmpty)) {
      setState(() {
        notice = '';
        error = register
            ? 'Enter a valid email and a password of at least 10 characters.'
            : 'Enter your email and password.';
      });
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() { busy = true; error = ''; notice = ''; });
    try {
      if (register) {
        final result = await api.auth.signUp(email: address, password: secret);
        if (result.session == null && mounted) {
          setState(() {
            register = false;
            password.clear();
            notice = 'If registration is accepted, check your email for a confirmation link, then return here to sign in.';
          });
        }
      } else {
        await api.auth.signInWithPassword(email: address, password: secret);
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) setState(() => error = 'Unable to connect. Check your internet connection and try again.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: AutofillGroup(child: ListView(
        shrinkWrap: true, padding: const EdgeInsets.all(24), children: [
          const DotTailorLogo(),
          const SizedBox(height: 24),
          Text(register ? 'Create your account' : 'Welcome to Dot Tailor',
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          const Text('Your tailoring business, organised.'),
          const SizedBox(height: 24),
          TextField(
            controller: email, enabled: !busy,
            keyboardType: TextInputType.emailAddress,
            textCapitalization: TextCapitalization.none,
            autocorrect: false,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(labelText: 'Email address', prefixIcon: Icon(Icons.email_outlined)),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: password, enabled: !busy, obscureText: !showPassword,
            autocorrect: false, enableSuggestions: false,
            autofillHints: register ? const [AutofillHints.newPassword] : const [AutofillHints.password],
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => submit(),
            decoration: InputDecoration(labelText: 'Password', prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(tooltip: showPassword ? 'Hide password' : 'Show password',
                onPressed: () => setState(() => showPassword = !showPassword),
                icon: Icon(showPassword ? Icons.visibility_off : Icons.visibility))),
          ),
          const SizedBox(height: 12),
          if (error.isNotEmpty) Text(error, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          if (notice.isNotEmpty) Card(child: Padding(padding: const EdgeInsets.all(12), child: Text(notice))),
          const SizedBox(height: 8),
          FilledButton(onPressed: busy ? null : submit,
              child: Text(busy ? 'Please wait…' : register ? 'Register' : 'Sign in')),
          TextButton(onPressed: busy ? null : () => setState(() {
            register = !register; error = ''; notice = ''; password.clear(); showPassword = false;
          }), child: Text(register ? 'Already registered? Sign in' : 'Create an account')),
          const SizedBox(height: 16),
          const Text('Development pilot · Use fictional shop records only. Phone login and password recovery will be added after testing.',
              style: TextStyle(fontSize: 12)),
        ],
      )),
    ))),
  );
}
class ShopGate extends StatefulWidget{const ShopGate({super.key});@override State<ShopGate> createState()=>_ShopGateState();}
class _ShopGateState extends State<ShopGate>{List<RowData>? memberships;String? selected,error;bool busy=false;@override void initState(){super.initState();load();}Future<void> load() async{try{final uid=api.auth.currentUser!.id;final staff=rows(await api.from('shop_members').select('shop_id,role,display_name').eq('user_id',uid).eq('active',true));final workers=rows(await api.from('employees').select('shop_id,name').eq('user_id',uid).eq('active',true));final r=<RowData>[];for(final member in [...staff,...workers.where((w)=>!staff.any((m)=>m['shop_id']==w['shop_id'])).map((w)=>{...w,'role':'employee'})]){final shopData=await api.from('shops').select('name,currency,unit').eq('id',member['shop_id']).maybeSingle();if(shopData!=null)r.add({...member,'name':member['name']??(val(member,'display_name').isNotEmpty?member['display_name']:member['role']),'shops':shopData});}if(mounted)setState((){memberships=r;selected=r.length==1?r.first['shop_id'] as String:null;error=null;});}catch(e){if(mounted)setState(()=>error='$e');}}
 Future<void> setup(bool join) async{final d=await editFields(context,join?'Join a shop':'Create your shop',join?[const Field('code','Invitation code')]:[const Field('shop','Shop name'),const Field('name','Your name'),const Field('currency','Currency','AFN'),const Field('unit','Measurement unit','in',['in','cm'])]);if(d==null||!mounted)return;setState(()=>busy=true);try{if(join){await api.rpc('accept_invite',params:{'code':d['code']});await load();}else{final id=await api.rpc('v03_create_shop',params:{'n':d['shop'],'person':d['name'],'currency_code':d['currency']!.toUpperCase(),'measurement_unit':d['unit']});await load();if(mounted)setState(()=>selected=id.toString());}}catch(e){if(mounted)showError(context,e);}finally{if(mounted)setState(()=>busy=false);}}
 @override Widget build(BuildContext context){if(selected!=null&&memberships!=null){final r=memberships!.where((m)=>m['shop_id']==selected).firstOrNull;if(r!=null)return Workspace(key:ValueKey(selected),member:r,onSwitch:()=>setState(()=>selected=null));}return Scaffold(appBar:AppBar(title:const Row(children:[DotTailorLogo(compact:true),SizedBox(width:10),Expanded(child:Text('Your shops',overflow:TextOverflow.ellipsis))]),actions:[IconButton(onPressed:()=>api.auth.signOut(),icon:const Icon(Icons.logout))]),body:ListView(padding:const EdgeInsets.all(20),children:[if(error!=null)...[Text(error!),TextButton(onPressed:load,child:const Text('Retry'))]else if(memberships==null)const Center(child:CircularProgressIndicator())else ...[for(final m in memberships!)Card(child:ListTile(title:Text('${m['shops']['name']}'),subtitle:Text('${m['role']}'),onTap:()=>setState(()=>selected=m['shop_id'] as String))),FilledButton(onPressed:busy?null:()=>setup(false),child:const Text('Create shop')),OutlinedButton(onPressed:busy?null:()=>setup(true),child:const Text('Join with invitation'))]]));}}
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
    title: Text(widget.title),
    content: Form(key: form, child: SizedBox(width: 420, child: SingleChildScrollView(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        for (final f in widget.fields) Padding(padding: const EdgeInsets.only(bottom: 12),
          child: f.options == null ? TextFormField(
            controller: controllers[f.key],
            decoration: InputDecoration(labelText: f.label),
            validator: (v) => f.required && (v ?? '').trim().isEmpty ? 'Required' : null,
          ) : DropdownButtonFormField<String>(
            initialValue: controllers[f.key]!.text,
            isExpanded: true,
            decoration: InputDecoration(labelText: f.label),
            items: f.options!.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
            onChanged: (v) => controllers[f.key]!.text = v ?? '',
          )),
      ]),
    ))),
    actions: [
      TextButton(onPressed: () => close(false), child: const Text('Cancel')),
      FilledButton(onPressed: () => close(true), child: const Text('Save')),
    ],
  );
}
void showError(BuildContext c,Object error){if(c.mounted)ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text('$error')));}
class Workspace extends StatefulWidget{final RowData member;final VoidCallback onSwitch;const Workspace({super.key,required this.member,required this.onSwitch});@override State<Workspace> createState()=>_WorkspaceState();}
class _WorkspaceState extends State<Workspace>{int tab=0;bool busy=true;String? error;String search='';List<RowData> customers=[],employees=[],orders=[],payments=[];String get shop=>widget.member['shop_id'] as String;String get role=>widget.member['role'] as String;bool get owner=>role=='owner';bool get worker=>role=='employee';RowData get settings=>Map<String,dynamic>.from(widget.member['shops'] as Map);String fmt(dynamic n)=>'${settings['currency']} ${money(n).toStringAsFixed(2)}';@override void initState(){super.initState();refresh();}
 Future<List<RowData>> fetch(String table)=>api.from(table).select().eq('shop_id',shop).then(rows);
 Future<void> refresh() async{if(mounted)setState((){busy=true;error=null;});try{if(worker){orders=rows(await api.rpc('v03_worker_jobs',params:{'s':shop}));}else{customers=(await fetch('customers')).map((c)=>{...c,'name':c['full_name']}).toList();employees=await fetch('employees');orders=rows(await api.rpc('v03_orders',params:{'s':shop}));payments=owner?await fetch('payments'):[];}if(mounted)setState(()=>busy=false);}catch(e){if(mounted)setState((){error='$e';busy=false;});}}
 Future<void> action(Future<void> Function() work) async{if(busy||!mounted)return;setState(()=>busy=true);try{await work();await refresh();}catch(e){if(mounted){setState(()=>busy=false);showError(context,e);}}}
 RowData? find(List<RowData> data,dynamic id)=>data.where((r)=>r['id']==id).firstOrNull;String customerName(RowData o)=>find(customers,o['customer_id'])?['name']?.toString()??'Customer';String employeeName(RowData o)=>find(employees,o['employee_id'])?['name']?.toString()??'Unassigned';num received(RowData o)=>payments.where((p)=>p['order_id']==o['id']).fold<num>(0,(a,p)=>a+money(p['amount']));num remaining(RowData o)=>money(o['price'])-received(o);bool active(RowData o)=>!['Delivered','Cancelled'].contains(o['status']);
 Future<void> customerForm([RowData? c]) async{final d=await editFields(context,c==null?'Add customer':'Edit customer',[Field('name','Full name',c?['name']??''),Field('phone','Phone (optional)',c?['phone']??'',null,false),Field('notes','Notes',c?['notes']??'',null,false)]);if(d==null||!mounted)return;await action(()async{if(c==null){await api.from('customers').insert({'shop_id':shop,'full_name':d['name'],'phone':d['phone'],'notes':d['notes']});}else{await api.from('customers').update({'full_name':d['name'],'phone':d['phone'],'notes':d['notes']}).eq('id',c['id']).eq('shop_id',shop);}});}
 Future<List<RowData>> measurements(RowData c)=>api.rpc('v03_measurements',params:{'s':shop,'c':c['id']}).then(rows);
 Future<void> addMeasure(RowData c,List<RowData> existing) async{final latest=existing.firstOrNull;final old=(latest?['values'] as Map?)??{};final names={...measurementFields,...old.keys.map((x)=>x.toString())};final custom=await editFields(context,'Measurements',[Field('garment','Garment',latest?['garment']??'Perahan Tunban'),Field('unit','Unit',latest?['unit']??settings['unit'],['in','cm']),for(final name in names)Field('m:$name',name,old[name]?.toString()??'',null,false),const Field('customName','Additional measurement name','',null,false),const Field('customValue','Additional measurement value','',null,false),Field('notes','Notes',latest?['notes']??'',null,false)]);if(custom==null||!mounted)return;final values=<String,num>{};try{for(final e in custom.entries.where((x)=>x.key.startsWith('m:')&&x.value.isNotEmpty)){final n=num.parse(e.value);if(!n.isFinite||n<=0)throw const FormatException('Use positive measurements');values[e.key.substring(2)]=n;}if(custom['customName']!.isNotEmpty){final n=num.parse(custom['customValue']!);if(!n.isFinite||n<=0)throw const FormatException('Use a positive custom measurement');values[custom['customName']!]=n;}if(values.isEmpty)throw const FormatException('At least one measurement required');}catch(e){if(mounted)showError(context,e);return;}await action(()async{await api.rpc('v03_save_measurement',params:{'s':shop,'c':c['id'],'g':custom['garment'],'u':custom['unit'],'v':values,'n':custom['notes']});});}
 Future<void> customerDetail(RowData c) async{try{final m=await measurements(c);if(!mounted)return;final choice=await stableDialog<String>(context,(ctx)=>AlertDialog(title:Text(val(c,'name')),content:SizedBox(width:440,child:SingleChildScrollView(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(val(c,'phone')),Text(val(c,'notes')),const Divider(),const Text('Measurement history'),for(final v in m)ListTile(title:Text('${v['garment']} · ${v['unit']}'),subtitle:Text('${val(v,'created_at').substring(0,10)}\n${(v['values'] as Map).entries.map((e)=>'${e.key}: ${e.value}').join(' · ')}')),const Divider(),const Text('Order history'),for(final o in orders.where((o)=>o['customer_id']==c['id']))ListTile(title:Text('#${o['number']} · ${o['garment']}'),subtitle:Text(val(o,'status')))]))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,'edit'),child:const Text('Edit')),FilledButton(onPressed:()=>Navigator.pop(ctx,'measure'),child:const Text('New measurements'))]));if(!mounted)return;if(choice=='edit')await customerForm(c);if(choice=='measure')await addMeasure(c,m);}catch(e){if(mounted)showError(context,e);}}
 Future<void> employeeForm([RowData? e]) async{final d=await editFields(context,e==null?'Add employee':'Edit employee',[Field('name','Name',e?['name']??''),Field('phone','Phone',e?['phone']??'',null,false),Field('role_name','Role',e?['role_name']??'Tailor')]);if(d==null||!mounted)return;await action(()async{final r=d;if(e==null){await api.from('employees').insert({'shop_id':shop,...r});}else{await api.from('employees').update(r).eq('shop_id',shop).eq('id',e['id']);}});}
 Future<void> invite(RowData e) async{try{final token=await api.rpc('create_invite',params:{'emp':e['id']});if(!mounted)return;await stableDialog<void>(context,(ctx)=>AlertDialog(title:const Text('Invitation · valid 24 hours'),content:SelectableText('$token'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Close'))]));}catch(e){if(mounted)showError(context,e);}}
 Future<RowData?> pick(String title,List<RowData> list,String Function(RowData) label) =>stableDialog<RowData>(context,(ctx)=>SimpleDialog(title:Text(title),children:[for(final r in list)SimpleDialogOption(onPressed:()=>Navigator.pop(ctx,r),child:Text(label(r))),if(list.isEmpty)const Padding(padding:EdgeInsets.all(20),child:Text('No records available'))]));
 Future<void> orderForm() async{final c=await pick('Select customer',customers.where((c)=>c['archived']!=true).toList(),(r)=>val(r,'name'));if(c==null||!mounted)return;try{final m=await measurements(c);if(!mounted)return;final versions=[<String,dynamic>{'id':null,'garment':'No measurements'},...m];final chosen=await pick('Select measurement version',versions,(r)=>r['id']==null?'No measurements':'${r['garment']} · ${val(r,'created_at').substring(0,10)}');if(chosen==null||!mounted)return;final d=await editFields(context,'Create order',[Field('garment','Garment',chosen['id']==null?'Perahan Tunban':val(chosen,'garment')),const Field('quantity','Quantity','1'),Field('due','Due date (YYYY-MM-DD)',dateNow()),const Field('price','Total price','0'),const Field('advance','Advance payment','0'),const Field('fabric','Fabric provider','Customer',['Customer','Shop']),const Field('notes','Instructions','',null,false)]);if(d==null||!mounted)return;final e=await pick('Assign employee (optional)',[<String,dynamic>{'id':null,'name':'Unassigned'},...employees.where((e)=>e['active']==true)],(r)=>val(r,'name'));if(e==null||!mounted)return;final requestId=const Uuid().v4();await action(()async{await api.rpc('v03_create_order',params:{'s':shop,'c':c['id'],'g':d['garment'],'q':int.parse(d['quantity']!),'d':d['due'],'e':e['id'],'p':num.parse(d['price']!),'a':num.parse(d['advance']!),'f':d['fabric'],'n':d['notes'],'m':chosen['id'],'request_id':requestId});});}catch(e){if(mounted)showError(context,e);}}
 Future<void> orderDetail(RowData o) async{final n=nextStatus(val(o,'status'));final allowed=o['simple']==true&&n!=null&&n!='Assigned'&&(!worker||['Cutting','Stitching','Finishing','Quality check'].contains(n));final snap=o['snapshot'] as Map?;final choice=await stableDialog<String>(context,(ctx)=>AlertDialog(title:Text('Order #${o['number']}'),content:SizedBox(width:430,child:SingleChildScrollView(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('${o['garment']} × ${o['quantity']}'),Text('Status: ${o['status']} · Due ${o['due_date']}'),if(!worker)Text('Customer: ${customerName(o)} · ${employeeName(o)}'),if(owner)Text('Total ${fmt(o['price'])} · Balance ${fmt(remaining(o))}'),Text(val(o,'notes')),if(o['simple']!=true)const Text('Multiple production jobs: this pilot shows a summary only.'),const Divider(),Text(snap==null?'No measurements':'Measurements (${snap['unit']})'),if(snap!=null)for(final e in (snap['values'] as Map).entries)ListTile(dense:true,title:Text('${e.key}'),trailing:Text('${e.value}')),if(!worker&&o['contacted_at']!=null)const Text('Customer contact recorded')]))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Close')),if(!worker&&o['simple']==true&&active(o)&&o['status']!='Ready'&&o['status']!='Quality check')TextButton(onPressed:()=>Navigator.pop(ctx,'assign'),child:const Text('Assign')),if(owner&&remaining(o)>0&&o['status']!='Cancelled')TextButton(onPressed:()=>Navigator.pop(ctx,'pay'),child:const Text('Payment')),if(!worker&&o['status']=='Ready'&&o['contacted_at']==null)TextButton(onPressed:()=>Navigator.pop(ctx,'contact'),child:const Text('Record contact')),if(!worker&&o['simple']==true&&o['status']=='Quality check')TextButton(onPressed:()=>Navigator.pop(ctx,'return'),child:const Text('Return work')),if(allowed)FilledButton(onPressed:()=>Navigator.pop(ctx,'next'),child:Text(n=='Ready'?'Approve quality':'Move to $n'))]));if(choice==null||!mounted)return;
 if(choice=='assign'){final e=await pick('Select employee',employees.where((e)=>e['active']==true).toList(),(r)=>val(r,'name'));if(e!=null&&mounted)await action(()async{await api.rpc('v03_assign',params:{'s':shop,'o':o['id'],'e':e['id']});});}else if(choice=='pay'){final d=await editFields(context,'Record payment',[Field('amount','Amount',remaining(o).toStringAsFixed(2)),const Field('method','Payment method','Cash',['Cash','Transfer','Other'])]);if(d!=null&&mounted){final id=const Uuid().v4();await action(()async{await api.rpc('v03_payment',params:{'s':shop,'o':o['id'],'a':num.parse(d['amount']!),'m':d['method'],'request_id':id});});}}else{await action(()async{if(choice=='contact'){await api.rpc('v03_contact',params:{'s':shop,'o':o['id']});}else{await api.rpc('v03_advance',params:{'s':shop,'o':o['id'],'n':choice=='return'?'Finishing':n});}});}}

 String orderFilter='All';
 void goTo(int index) {
   FocusManager.instance.primaryFocus?.unfocus();
   setState(() { tab=index; search=''; orderFilter='All'; });
 }

 Widget heading(String title,String subtitle) => Padding(
   padding: const EdgeInsets.only(bottom:16),
   child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
     Text(title, style:Theme.of(context).textTheme.headlineMedium),
     const SizedBox(height:4),
     Text(subtitle,style:TextStyle(color:Theme.of(context).colorScheme.onSurfaceVariant)),
   ]),
 );

 Widget section(String title,{VoidCallback? viewAll}) => Padding(
   padding:const EdgeInsets.only(top:20,bottom:8),
   child:Row(children:[Expanded(child:Text(title,style:Theme.of(context).textTheme.titleLarge)),
     if(viewAll!=null)TextButton(onPressed:viewAll,child:const Text('View all'))]),
 );

 Widget emptyState(IconData icon,String title,String description,{String? actionLabel,VoidCallback? onAction}) {
   final c=Theme.of(context).colorScheme;
   return Card(child:Padding(padding:const EdgeInsets.symmetric(vertical:28,horizontal:18),
     child:Column(children:[
       CircleAvatar(radius:27,backgroundColor:c.primaryContainer,foregroundColor:c.onPrimaryContainer,child:Icon(icon,size:26)),
       const SizedBox(height:14),Text(title,textAlign:TextAlign.center,style:Theme.of(context).textTheme.titleMedium),
       const SizedBox(height:5),Text(description,textAlign:TextAlign.center,style:TextStyle(color:c.onSurfaceVariant)),
       if(actionLabel!=null&&onAction!=null)...[const SizedBox(height:12),OutlinedButton.icon(onPressed:onAction,icon:const Icon(Icons.add),label:Text(actionLabel))],
     ])));
 }

 bool overdue(RowData o)=>active(o)&&o['status']!='Ready'&&val(o,'due_date').isNotEmpty&&val(o,'due_date').compareTo(dateNow())<0;
 Widget statusPill(String status) {
   final c=Theme.of(context).colorScheme;
   final Color bg; final Color fg;
   if(status=='Ready'||status=='Delivered'){bg=c.primaryContainer;fg=c.onPrimaryContainer;}
   else if(status=='Cancelled'||status=='Overdue'){bg=c.errorContainer;fg=c.onErrorContainer;}
   else if(status=='Quality check'||status=='On hold'){bg=c.tertiaryContainer;fg=c.onTertiaryContainer;}
   else{bg=c.secondaryContainer;fg=c.onSecondaryContainer;}
   return Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:5),
     decoration:BoxDecoration(color:bg,borderRadius:BorderRadius.circular(20)),
     child:Text(status,style:TextStyle(color:fg,fontWeight:FontWeight.w600,fontSize:12)));
 }

 Widget orderTile(RowData o) {
   final c=Theme.of(context).colorScheme;
   return Card(child:InkWell(borderRadius:BorderRadius.circular(18),onTap:()=>orderDetail(o),
     child:Padding(padding:const EdgeInsets.all(15),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
       Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
         CircleAvatar(backgroundColor:c.primaryContainer,foregroundColor:c.onPrimaryContainer,child:const Icon(Icons.checkroom_outlined)),
         const SizedBox(width:12),
         Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
           Text(worker?val(o,'garment'):customerName(o),style:Theme.of(context).textTheme.titleMedium),
           const SizedBox(height:3),
           Text('#${o['number']} · ${o['garment']} × ${o['quantity']}',style:TextStyle(color:c.onSurfaceVariant)),
         ])),
         const Icon(Icons.chevron_right,size:20),
       ]),
       const SizedBox(height:12),
       Wrap(spacing:8,runSpacing:8,crossAxisAlignment:WrapCrossAlignment.center,children:[
         statusPill(val(o,'status')),if(overdue(o))statusPill('Overdue'),
         Text(val(o,'due_date').isEmpty?'No due date':'Due ${o['due_date']}',style:TextStyle(color:c.onSurfaceVariant,fontSize:12)),
       ]),
       if(owner)...[const Divider(height:22),Row(children:[
         Expanded(child:Text('Balance',style:TextStyle(color:c.onSurfaceVariant))),
         Flexible(child:Text(fmt(remaining(o)),textAlign:TextAlign.end,style:Theme.of(context).textTheme.titleMedium)),
       ])],
     ]))));
 }

 Widget metric(String label,String value,{IconData icon=Icons.insights_outlined,bool warning=false}) {
   final c=Theme.of(context).colorScheme;
   final fg=warning?c.onErrorContainer:c.onPrimaryContainer;
   return Card(child:Padding(padding:const EdgeInsets.all(14),
     child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
       Container(padding:const EdgeInsets.all(7),decoration:BoxDecoration(
         color:warning?c.errorContainer:c.primaryContainer,borderRadius:BorderRadius.circular(10)),
         child:Icon(icon,size:18,color:fg)),
       const SizedBox(height:9),Text(label,style:TextStyle(color:c.onSurfaceVariant)),
       const SizedBox(height:3),Text(value,style:Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight:FontWeight.w800)),
     ])));
 }
 Widget metrics()=>LayoutBuilder(builder:(context, constraints) {
   final count=constraints.maxWidth>=660?4:2;
   final width=(constraints.maxWidth-10*(count-1))/count;
   return Wrap(spacing:10,runSpacing:2,children:[
     SizedBox(width:width,child:metric('Active','${orders.where(active).length}',icon:Icons.inventory_2_outlined)),
     SizedBox(width:width,child:metric('In progress','${orders.where((o)=>['Assigned','Cutting','Stitching','Finishing','Quality check'].contains(o['status'])).length}',icon:Icons.timelapse)),
     SizedBox(width:width,child:metric('Ready','${orders.where((o)=>o['status']=='Ready').length}',icon:Icons.task_alt)),
     SizedBox(width:width,child:metric('Overdue','${orders.where(overdue).length}',icon:Icons.event_busy_outlined,warning:true)),
   ]);
 });

 Widget searchBox(String hint)=>TextField(key:ValueKey(tab),
   decoration:InputDecoration(prefixIcon:const Icon(Icons.search),hintText:hint),
   onChanged:(s)=>setState(()=>search=s.trim().toLowerCase()));

 Widget financeCard() => Container(
   width:double.infinity,padding:const EdgeInsets.all(20),
   decoration:BoxDecoration(borderRadius:BorderRadius.circular(24),
     gradient:const LinearGradient(colors:[dotNavy,dotTeal],begin:Alignment.topLeft,end:Alignment.bottomRight)),
   child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
     const Row(children:[Icon(Icons.account_balance_wallet_outlined,color:dotMint),SizedBox(width:9),
       Expanded(child:Text('Payments received · all time',style:TextStyle(color:Colors.white70)))]),
     const SizedBox(height:12),
     Text(fmt(payments.fold<num>(0,(s,p)=>s+money(p['amount']))),
       style:const TextStyle(fontSize:30,fontWeight:FontWeight.w800,color:Colors.white)),
     const SizedBox(height:16),const Divider(color:Colors.white24),
     const SizedBox(height:8),
     const Text('Outstanding balance',style:TextStyle(color:Colors.white70)),
     const SizedBox(height:4),
     Text(fmt(orders.where((o)=>o['status']!='Cancelled').fold<num>(0,(s,o)=>s+remaining(o))),
       style:const TextStyle(color:dotMint,fontWeight:FontWeight.w700,fontSize:20)),
   ]),
 );

 Widget quickActions()=>Wrap(spacing:8,runSpacing:8,children:[
   if(owner)FilledButton.icon(onPressed:orderForm,icon:const Icon(Icons.add),label:const Text('New order')),
   OutlinedButton.icon(onPressed:()=>customerForm(),icon:const Icon(Icons.person_add_alt),label:const Text('Add customer')),
   if(owner)OutlinedButton.icon(onPressed:()=>employeeForm(),icon:const Icon(Icons.group_add_outlined),label:const Text('Add employee')),
 ]);

 Widget content() {
   final c=Theme.of(context).colorScheme;
   if(worker||tab==1){
     final list=orders.where((o){
       final matches=('#${o['number']} ${o['garment']} ${worker?'':customerName(o)}').toLowerCase().contains(search);
       final filter=orderFilter=='All'||(orderFilter=='Active'&&active(o))||(orderFilter=='Overdue'&&overdue(o))||val(o,'status')==orderFilter;
       return matches&&filter;
     }).toList();
     return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
       heading(worker?'My assigned jobs':'Orders',worker?'Manage your assigned production work':'Track garments from order to delivery'),
       searchBox('Search orders'),
       const SizedBox(height:12),
       SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[
         for(final filter in ['All','Active','Ready','Overdue','Delivered'])
           Padding(padding:const EdgeInsets.only(right:8),child:ChoiceChip(label:Text(filter),
             selected:orderFilter==filter,onSelected:(_)=>setState(()=>orderFilter=filter))),
       ])),
       const SizedBox(height:12),Text('${list.length} ${list.length==1?'record':'records'}',style:TextStyle(color:c.onSurfaceVariant)),
       if(list.isEmpty)emptyState(Icons.checkroom_outlined,orders.isEmpty?'No orders yet':'No matching orders',
         orders.isEmpty?(worker?'Assigned jobs will appear here.':'Create your first order to start tracking work.'):'Try another search or filter.',
         actionLabel:owner&&orders.isEmpty?'New order':null,onAction:owner&&orders.isEmpty?orderForm:null),
       for(final o in list.reversed)orderTile(o),
     ]);
   }
   if(tab==2){
     final list=customers.where((record)=>'${record['name']} ${record['phone']}'.toLowerCase().contains(search)).toList();
     return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
       heading('Customers','Contact details, measurements and order history'),
       searchBox('Search name or phone number'),const SizedBox(height:12),
       Text('${list.length} customers',style:TextStyle(color:c.onSurfaceVariant)),
       if(list.isEmpty)emptyState(Icons.people_outline,customers.isEmpty?'Your customer list is empty':'No matching customers',
         customers.isEmpty?'Save your first customer and their measurements.':'Try a different name or number.',
         actionLabel:customers.isEmpty?'Add customer':null,onAction:customers.isEmpty?()=>customerForm():null),
       for(final record in list)Card(child:ListTile(contentPadding:const EdgeInsets.symmetric(horizontal:16,vertical:8),
         leading:CircleAvatar(backgroundColor:c.primaryContainer,foregroundColor:c.onPrimaryContainer,
           child:Text(val(record,'name').trim().isEmpty?'?':val(record,'name').trim().characters.first.toUpperCase())),
         title:Text(val(record,'name')),subtitle:Text(val(record,'notes').startsWith('[DOT DEMO v1]')?'Sample customer · fictional measurements':val(record,'phone').isEmpty?'No phone recorded':val(record,'phone')),
         trailing:const Icon(Icons.chevron_right),onTap:()=>customerDetail(record))),
     ]);
   }
   if(tab==3){
     return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
       heading('Team','Manage your employees and assigned work'),
       if(employees.isEmpty)emptyState(Icons.badge_outlined,'No employees yet','Add your first employee to assign tailoring jobs.',
         actionLabel:owner?'Add employee':null,onAction:owner?()=>employeeForm():null),
       for(final e in employees)Card(child:ListTile(contentPadding:const EdgeInsets.symmetric(horizontal:16,vertical:8),
         leading:CircleAvatar(backgroundColor:c.secondaryContainer,foregroundColor:c.onSecondaryContainer,child:const Icon(Icons.person_outline)),
         title:Text(val(e,'name')),subtitle:Text('${e['role_name']} · ${orders.where((o)=>o['employee_id']==e['id']&&active(o)).length} active jobs\n${e['user_id']==null?'Managed by shop':'Connected account'}'),
         onTap:owner?()=>employeeForm(e):null,
         trailing:owner&&e['user_id']==null?IconButton(tooltip:'Invite employee',onPressed:()=>invite(e),icon:const Icon(Icons.person_add_alt)):const Icon(Icons.chevron_right))),
     ]);
   }
   if(tab==4){
     return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
       heading('Reports','An overview of your shop performance'),
       if(owner)financeCard(),
       section('Production overview'),metrics(),section('Orders by status'),
       Card(child:Column(children:[
         for(final s in [...stages,'Cancelled','On hold'])ListTile(title:Text(s),trailing:Text('${orders.where((o)=>o['status']==s).length}',style:Theme.of(context).textTheme.titleMedium)),
       ])),
     ]);
   }
   return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
     heading('Hello, ${widget.member['name']}','Here is what is happening in your shop.'),
     if(owner)financeCard(),
     section('Quick actions'),quickActions(),
     section('Production overview'),metrics(),
     section('Recent orders',viewAll:()=>goTo(1)),
     if(orders.isEmpty)emptyState(Icons.checkroom_outlined,'No orders yet','Your recent tailoring orders will appear here.',
       actionLabel:owner?'Create order':null,onAction:owner?orderForm:null),
     for(final o in orders.reversed.take(5))orderTile(o),
   ]);
 }
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Row(children:[const DotTailorLogo(compact:true),const SizedBox(width:10),Expanded(child:Text('${settings['name']}',maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:16,fontWeight:FontWeight.w600,color:Colors.white)))]),actions:[IconButton(tooltip:'Refresh',onPressed:busy?null:refresh,icon:const Icon(Icons.refresh)),PopupMenuButton<String>(onSelected:(v)async{if(v=='switch'){FocusManager.instance.primaryFocus?.unfocus();widget.onSwitch();}if(v=='logout'){FocusManager.instance.primaryFocus?.unfocus();await api.auth.signOut();}if(v=='feedback'){final d=await editFields(context,'Feedback',[const Field('message','Tell us what could be improved')]);if(d!=null&&mounted)await action(()async{await api.from('feedback').insert({'shop_id':shop,'message':d['message']});});}},itemBuilder:(_)=>const [PopupMenuItem(value:'switch',child:Text('Switch shop')),PopupMenuItem(value:'feedback',child:Text('Feedback')),PopupMenuItem(value:'logout',child:Text('Sign out'))])]),body:busy?const Center(child:CircularProgressIndicator()):error!=null?Center(child:Column(mainAxisSize:MainAxisSize.min,children:[Text(error!),TextButton(onPressed:refresh,child:const Text('Retry'))])):RefreshIndicator(onRefresh:refresh,child:ListView(physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.fromLTRB(20,22,20,100),children:[Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:760),child:content()))])),floatingActionButton:busy||worker||tab==4||(!owner&&tab!=2)?null:FloatingActionButton.extended(onPressed:tab==2?()=>customerForm():tab==3?()=>employeeForm():orderForm,icon:const Icon(Icons.add),label:Text(tab==2?'Customer':tab==3?'Employee':'Order')),bottomNavigationBar:worker?null:NavigationBar(selectedIndex:tab,onDestinationSelected:goTo,destinations:const [NavigationDestination(icon:Icon(Icons.home_outlined),label:'Home'),NavigationDestination(icon:Icon(Icons.list_alt),label:'Orders'),NavigationDestination(icon:Icon(Icons.people_outline),label:'Customers'),NavigationDestination(icon:Icon(Icons.badge_outlined),label:'Team'),NavigationDestination(icon:Icon(Icons.bar_chart),label:'Reports')]));}
