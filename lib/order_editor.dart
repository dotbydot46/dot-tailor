import 'package:flutter/foundation.dart' show mapEquals;
import 'dart:convert';
import 'pieces.dart';
import 'draft_guard.dart';
import 'order_measurement.dart';
import 'package:flutter/material.dart';
import 'localisation.dart';
import 'garment_preferences.dart';
import 'measurement_studio.dart';

typedef OrderRow=Map<String,dynamic>;
String orderDate(DateTime d)=>d.toIso8601String().substring(0,10);
String orderValue(OrderRow r,String k)=>(r[k]??'').toString();
String normalizeOrderNumber(String raw){
 var value=raw.trim();
 const latin='0123456789',arabic='٠١٢٣٤٥٦٧٨٩',persian='۰۱۲۳۴۵۶۷۸۹';
 for(var i=0;i<10;i++){value=value.replaceAll(arabic[i],latin[i]).replaceAll(persian[i],latin[i]);}
 return value.replaceAll('٫','.');
}
num? parseOrderAmount(String raw){
 final value=normalizeOrderNumber(raw);
 if(!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(value))return null;
 final n=num.tryParse(value);
 return n!=null&&n.isFinite&&n>=0?n:null;
}
int? parseOrderQuantity(String raw){
 final value=normalizeOrderNumber(raw);
 return RegExp(r'^\d+$').hasMatch(value)?int.tryParse(value):null;
}
String? orderValidation(String quantity,String total,String advance){
 final q=parseOrderQuantity(quantity);
 final p=parseOrderAmount(total);
 final a=parseOrderAmount(advance);
 if(q==null||q<1||q>1000)return 'Quantity must be between 1 and 1000.';
 if(p==null||!p.isFinite||p<0||a==null||!a.isFinite||a<0)return 'Enter valid non-negative amounts.';
 if(a>p)return 'Advance cannot exceed total price.';
 return null;
}
class OrderEditor extends StatefulWidget{
 final String customer,currency;
 final List<OrderRow> measurements,employees;
 final String defaultUnit;
 final OrderRow? copyFrom;
 final bool localOrder;
 final Future<OrderRow?> Function(String,String,String,Map)? onMeasure;
 final Future<void> Function(OrderRow)? onSave;
 final Widget Function(OrderRow,bool,int)? measurementCard;
 const OrderEditor({super.key,this.copyFrom,this.localOrder=false,this.measurementCard,this.onSave,this.defaultUnit='in',this.onMeasure,required this.customer,required this.currency,required this.measurements,required this.employees});
 @override State<OrderEditor> createState()=>_OrderEditorState();
}
class _OrderEditorState extends State<OrderEditor>{
 final form=GlobalKey<FormState>();
 final garment=TextEditingController(text:'Perahan Tunban');
 final colour=TextEditingController();
 final pieces=<String,OrderRow>{};
 OrderRow get cardData=>{
 'pieces':pieces,'quantity':parseOrderQuantity(quantity.text)??1,'snapshot':chosen,
 'colour':colour.text.trim(),'notes':StyleNote(notes.text,preferences).encode()};
 Future<void> editPiece(int i)async{
   final current=pieceAt(cardData,i);
   final snap=current['snapshot'] as Map;
   final originalShade=orderValue(current,'colour');
   var shade=originalShade;
   final action=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(
     scrollable:true,
     title:Text('${tr(ctx,'Card')} ${i+1}'),
     content:ConstrainedBox(constraints:const BoxConstraints(maxWidth:410),child:Column(
       crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[
       TextFormField(initialValue:shade,decoration:InputDecoration(prefixIcon:const Icon(Icons.palette_outlined),labelText:tr(ctx,'Fabric colour')),onChanged:(v)=>shade=v),
       const SizedBox(height:14),
       OutlinedButton.icon(icon:const Icon(Icons.straighten),onPressed:()=>Navigator.pop(ctx,'design'),label:const Tr('Measurements and design')),
       if(i>0&&pieces.containsKey('$i'))TextButton.icon(icon:const Icon(Icons.restore),onPressed:()=>Navigator.pop(ctx,'reset'),label:const Tr('Use card 1 details'))
     ])),
     actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Tr('Cancel')),
       FilledButton(onPressed:()=>Navigator.pop(ctx,'save'),child:const Tr('Save'))]));
   if(!mounted||action==null)return;
   if(i==0){
     setState((){
       colour.text=shade.trim();
       if(action=='design'){step=0;editingDesign=true;}
     });
     return;
   }
   if(action=='reset'){setState(()=>pieces.remove('$i'));return;}
   OrderRow? changes;
   if(action=='design'){
     changes=await Navigator.push<OrderRow>(context,MaterialPageRoute(builder:(_)=>MeasurementStudio(customer:'${widget.customer} · ${i+1}',unit:snap['unit']??widget.defaultUnit,garment:garment.text,lockGarment:true,old:Map.of(snap['values'] as Map),notes:current['notes'])));
     if(!mounted||changes==null)return;
   }
   final variant=Map<String,dynamic>.of(pieces['$i']??{});
   if(shade.trim()!=originalShade)variant['colour']=shade.trim();
   if(changes!=null){
     variant['notes']=changes['notes'];
     variant['snapshot']={...Map<String,dynamic>.from(snap),'values':changes['values']};
   }
   if(variant.isNotEmpty)setState(()=>pieces['$i']=variant);
 }
 final quantity=TextEditingController(text:'1');
 final total=TextEditingController();
 final advance=TextEditingController(text:'0');
 final notes=TextEditingController();
 DateTime due=DateUtils.addDaysToDate(DateTime.now(),3);
 String? measurement,employee;
 late final versions=widget.measurements.where(usableFitting).toList();
 bool measuring=false;
 Future<void> takeMeasurements({bool adjust=false})async{
   if(measuring||widget.onMeasure==null)return;
   setState(()=>measuring=true);
   try{
     final fresh=!adjust && widget.measurementCard!=null && versions.isNotEmpty;
     final current=chosen;
     final result=await widget.onMeasure!(garment.text,fresh?widget.defaultUnit:current?['unit']?.toString()??widget.defaultUnit,
       fresh?'':StyleNote(notes.text,preferences).encode(),fresh?{}:(current?['values'] as Map?)??{});
     if(!mounted||result==null)return;
     if(!usableFitting(result)){message('Save measurements before continuing.');return;}
     setState((){
       versions.insert(0,result);
       selectMeasurement(orderValue(result,'id'));
     });
   }catch(_){
     if(mounted)message('Measurement save failed');
   }finally{if(mounted)setState(()=>measuring=false);}
 }
 String fabric='Customer';
 final preferences=<String,String>{};
 int step=0;
 bool closing=false,initialised=false,editingDesign=false;
 OrderRow? get chosen=>versions.where((r)=>r['id']==measurement).firstOrNull;
 @override void didChangeDependencies(){
 super.didChangeDependencies();
 if(!initialised){initialised=true;if(versions.isNotEmpty){selectMeasurement(orderValue(versions.first,'id'));if(widget.measurementCard==null)step=1;}final source=widget.copyFrom;
 if(source!=null){
   final snapshot=source['snapshot'];
   final id=snapshot is Map?snapshot['id']:null;
   if(versions.any((v)=>v['id']==id)){
     selectMeasurement(id.toString());
     final design=StyleNote.decode(orderValue(source,'notes'));
     notes.text=design.notes;
     preferences..clear()..addAll(design.preferences)..remove('card_pattern');
   }else{selectMeasurement(null);}
   if(['Customer','Shop'].contains(source['fabric']))fabric=source['fabric'];
   if(widget.localOrder&&source['pieces'] is Map){
   for(final e in (source['pieces'] as Map).entries){
   final copy=Map<String,dynamic>.from(e.value)..remove('colour');
   if(copy.isNotEmpty)pieces[e.key.toString()]=copy;
   }
   }
   quantity.text=orderValue(source,'quantity');
   total.text=orderValue(source,'price');
   final date=DateTime.tryParse(orderValue(source,'due_date'));
   if(date!=null && date.isAfter(DateUtils.dateOnly(DateTime.now())))due=date;
   editingDesign=true;
   step=0;
 }
 original=draft;}
 }
 late final Map<String,Object?> original;
 Map<String,Object?> get draft=>{
   'pieces':jsonEncode(pieces),'colour':colour.text,'measurement':measurement,'employee':employee,'due':due,'fabric':fabric,
   'notes':notes.text,'garment':garment.text,'quantity':quantity.text,
   'total':total.text,'advance':advance.text,
   for(final e in preferences.entries) 'style-${e.key}':e.value,
 };
 void back(){
   if(closing||measuring)return;
   if(step>0){
     FocusScope.of(context).unfocus();
     setState(()=>step--);
   }else{
     leaveDraft(context,changed:!mapEquals(original,draft));
   }
 }
 void selectMeasurement(String? id){
 measurement=id;
 final record=chosen;
 garment.text=record==null?'Perahan Tunban':orderValue(record,'garment');
 final saved=StyleNote.decode(record==null?'':orderValue(record,'notes'));
 notes.text=saved.notes;
 preferences..clear()..addAll(saved.preferences)..remove('card_pattern');
 }
 @override void dispose(){for(final c in [garment,quantity,total,advance,notes,colour]){c.dispose();}super.dispose();}
 String? get problem=>orderValidation(quantity.text,total.text,advance.text);
 double get balance=>((parseOrderAmount(total.text)??0)-(parseOrderAmount(advance.text)??0)).toDouble();
 Future<void> chooseDate()async{
 final now=DateUtils.dateOnly(DateTime.now());
 final picked=await showDatePicker(context:context,initialDate:due,firstDate:now,lastDate:now.add(const Duration(days:3650)));
 if(picked!=null&&mounted)setState(()=>due=picked);
 }
 String recordStamp(OrderRow r){
   final raw=orderValue(r,'created_at');
   final date=DateTime.tryParse(raw)?.toLocal();
   return date==null?raw:date.toString().substring(0,16);
 }
 void adjustQuantity(int delta){
   final value=((parseOrderQuantity(quantity.text)??1)+delta).clamp(1,1000);
   quantity.text=value.toString();
   updateQuantity();
 }
 void updateQuantity(){
   final count=parseOrderQuantity(quantity.text);
   setState((){
     if(count!=null&&count>0&&count<=1000){
       pieces.removeWhere((k,_)=>int.parse(k)>=count);
     }
   });
 }
 Widget savedSelection(OrderRow? record){
   final theme=Theme.of(context);
   return Card(margin:const EdgeInsets.only(bottom:14),child:ListTile(
     onTap:()=>setState(()=>step=0),
     leading:Icon(Icons.straighten,color:theme.colorScheme.primary),
     title:Tr(record==null?'No measurements':record==versions.first?'Latest measurements':'Measurements'),
     subtitle:Text([tr(context,garment.text),if(record!=null)recordStamp(record)].join(' · ')),
     trailing:IconButton(tooltip:tr(context,'Change measurements or design'),onPressed:()=>setState(()=>step=0),icon:const Icon(Icons.edit_outlined)),
   ));
 }
 Widget dateOptions(){
   final now=DateTime.now();
   return Wrap(spacing:8,runSpacing:4,children:[
     for(final option in const {3:'In 3 days',7:'In 7 days'}.entries)
       ChoiceChip(label:Tr(option.value),showCheckmark:false,
         selected:DateUtils.isSameDay(due,DateTime(now.year,now.month,now.day+option.key)),
         onSelected:(_)=>setState(()=>due=DateTime(now.year,now.month,now.day+option.key))),
     ActionChip(avatar:const Icon(Icons.calendar_month,size:18),label:const Tr('Custom date'),onPressed:chooseDate),
   ]);
 }
 Future<void> proceed()async{
 if(closing||measuring)return;
 if(!usableFitting(chosen)){
   setState(()=>step=0);
   message('Save measurements before continuing.');
   return;
 }
 if(step==0&&garment.text.trim().isEmpty){message('Required');return;}
 if(step==1&&problem!=null){message(problem!);return;}
 if(step<2){FocusScope.of(context).unfocus();setState(()=>step++);return;}
 if(problem!=null||garment.text.trim().isEmpty){message(problem??'Required');return;}
 setState(()=>closing=true);
 final payload=<String,dynamic>{if(widget.localOrder)'pieces':{for(final e in pieces.entries)if(int.parse(e.key)<parseOrderQuantity(quantity.text)!)e.key:e.value},if(widget.localOrder && colour.text.trim().isNotEmpty)'colour':colour.text.trim(),'g':garment.text.trim(),'q':parseOrderQuantity(quantity.text)!,'d':orderDate(due),'p':parseOrderAmount(total.text)!,'a':parseOrderAmount(advance.text)!,'f':fabric,'n':StyleNote(notes.text,preferences).encode(),'m':measurement,'e':employee};
 try{
   await widget.onSave?.call(payload);
   if(mounted)Navigator.pop(context,payload);
 }catch(_){if(mounted){setState(()=>closing=false);message('Order save failed');}}
 }
 void message(String key)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Tr(key)));
 Widget field(TextEditingController c,String label,{bool number=false,int lines=1,bool readOnly=false})=>Padding(padding:const EdgeInsets.only(bottom:12),child:TextFormField(controller:c,readOnly:readOnly,maxLines:lines,keyboardType:number?const TextInputType.numberWithOptions(decimal:true):TextInputType.text,textDirection:number?TextDirection.ltr:null,decoration:InputDecoration(labelText:tr(context,label)),onChanged:(_){if(c==quantity){updateQuantity();}else{setState((){});}}));
 String money(num value)=>'${widget.currency} ${value.toStringAsFixed(value%1==0?0:2)}';
 Widget section(IconData icon,String title,List<Widget> children)=>Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[Row(children:[Icon(icon,color:Theme.of(context).colorScheme.primary),const SizedBox(width:8),Expanded(child:Tr(title,style:Theme.of(context).textTheme.titleMedium))]),const SizedBox(height:12),...children])));
 Widget pair(String label,String value)=>Padding(padding:const EdgeInsets.symmetric(vertical:5),child:Row(children:[Expanded(child:Tr(label)),Flexible(child:Text(value,textAlign:TextAlign.end))]));
 @override Widget build(BuildContext context){
 final lang=LanguageScope.of(context);
 final record=chosen;
 final selectedEmployee=widget.employees.where((e)=>e['id']==employee).firstOrNull;
 return PopScope(canPop:false,onPopInvokedWithResult:(popped,_){if(!popped)back();},child:AbsorbPointer(absorbing:closing||measuring,child:Scaffold(appBar:AppBar(title:Tr(widget.copyFrom==null?'Create order':'Duplicate order')),body:Form(key:form,child:ListView(key:ValueKey(step),padding:EdgeInsets.symmetric(vertical:16,horizontal:MediaQuery.sizeOf(context).width>872?(MediaQuery.sizeOf(context).width-840)/2:16),children:[
 Text(widget.customer,style:Theme.of(context).textTheme.headlineSmall),
 const SizedBox(height:12),
 Row(children:[for(int i=0;i<3;i++)Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:3),child:TweenAnimationBuilder<double>(
 duration:MediaQuery.disableAnimationsOf(context)?Duration.zero:const Duration(milliseconds:260),
 curve:Curves.easeOutCubic,tween:Tween(end:i<=step?1.0:0.0),
 builder:(_,value,__)=>LinearProgressIndicator(value:value,minHeight:5,borderRadius:BorderRadius.circular(6)))))]),
 const SizedBox(height:16),
 Row(children:[
 Container(padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:Theme.of(context).colorScheme.primaryContainer,borderRadius:BorderRadius.circular(14)),
 child:Icon([Icons.straighten_rounded,Icons.calendar_month_outlined,Icons.fact_check_outlined][step],color:Theme.of(context).colorScheme.onPrimaryContainer)),
 const SizedBox(width:12),
 Expanded(child:Tr(['Garment and measurements','Delivery and payment','Review order'][step],style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.bold))),
 ]),
 const SizedBox(height:16),
 if(step==0)...[
 if(widget.copyFrom!=null)Card(child:ListTile(leading:const Icon(Icons.copy_all_outlined),title:Text('${tr(context,"Duplicate order")} #${widget.copyFrom!["number"]}'),subtitle:const Tr('Check the price and date. Payment and worker are cleared.'))),
 if(widget.localOrder)field(colour,'Fabric colour'),
 if(widget.copyFrom!=null && record!=null && widget.onMeasure!=null)
 Padding(padding:const EdgeInsets.only(bottom:10),child:FilledButton.tonalIcon(onPressed:measuring?null:()=>takeMeasurements(adjust:true),icon:const Icon(Icons.tune),label:const Tr('Adjust copied measurements'))),
 if(record==null)Padding(padding:const EdgeInsets.only(bottom:12),child:Tr('Save measurements before continuing.',style:Theme.of(context).textTheme.titleMedium)),
 if(widget.onMeasure!=null)Padding(padding:const EdgeInsets.only(bottom:12),child:OutlinedButton.icon(
   onPressed:measuring?null:takeMeasurements,icon:const Icon(Icons.straighten),label:const Tr('New measurements'))),
 if(versions.isNotEmpty)DropdownButtonFormField<String>(key:ValueKey(measurement),initialValue:measurement,isExpanded:true,decoration:InputDecoration(labelText:tr(context,'Select measurement version')),items:[for(final r in versions)DropdownMenuItem(value:orderValue(r,'id'),child:Text('${tr(context,orderValue(r,'garment'))} · ${recordStamp(r)}'))],onChanged:(v){if(v!=null)setState(()=>selectMeasurement(v));}),
 const SizedBox(height:12),
 if(record!=null && widget.measurementCard!=null)
   widget.measurementCard!({...record,'notes':StyleNote(notes.text,preferences).encode()},record==versions.first,versions.length-versions.indexOf(record))
 else if(record!=null)Card(child:ExpansionTile(shape:const RoundedRectangleBorder(),collapsedShape:const RoundedRectangleBorder(),title:const Tr('Measurements'),subtitle:Text('${(record['values'] as Map? ?? {}).length} · ${tr(context,orderValue(record,'unit'))}'),children:[for(final e in (record['values'] as Map? ?? {}).entries)ListTile(dense:true,title:Text(measurementLabel(lang,e.key.toString())),trailing:Text(e.value.toString()))])),
 Padding(padding:const EdgeInsets.only(bottom:12),child:InputDecorator(decoration:InputDecoration(labelText:tr(context,'Garment')),child:Tr(garment.text))),
 StylePreferences(lang:lang,values:preferences,initiallyExpanded:editingDesign||(record==null&&widget.onMeasure==null),onChanged:(key,value)=>setState((){if(value.isEmpty){preferences.remove(key);}else{preferences[key]=value;}})),
 field(notes,'Instructions',lines:4),
 DropdownButtonFormField<String>(initialValue:fabric,decoration:InputDecoration(labelText:tr(context,'Fabric provider')),items:[for(final f in ['Customer','Shop'])DropdownMenuItem(value:f,child:Tr(f))],onChanged:(v)=>setState(()=>fabric=v!)),
 ]else if(step==1)...[
 savedSelection(record),
 Row(children:[
   Expanded(child:field(quantity,'Quantity',number:true)),
   const SizedBox(width:8),
   IconButton.outlined(tooltip:tr(context,'Decrease quantity'),icon:const Icon(Icons.remove),onPressed:parseOrderQuantity(quantity.text)==1?null:()=>adjustQuantity(-1)),
   IconButton.outlined(tooltip:tr(context,'Increase quantity'),icon:const Icon(Icons.add),onPressed:parseOrderQuantity(quantity.text)==1000?null:()=>adjustQuantity(1)),
 ]),
 if(widget.localOrder&&record!=null&&(parseOrderQuantity(quantity.text)??1)>1)...[
 const Padding(padding:EdgeInsets.only(bottom:8),child:Tr('Cards follow the first until edited.')),
 PieceStrip(order:cardData,onTap:editPiece)],
 Card(color:Theme.of(context).colorScheme.surfaceContainerLow,child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
 Row(children:[Icon(Icons.event_available_outlined,color:Theme.of(context).colorScheme.primary),const SizedBox(width:8),const Expanded(child:Tr('Collection date')),Text(orderDate(due),textDirection:TextDirection.ltr,style:Theme.of(context).textTheme.titleMedium)]),
 const SizedBox(height:8),dateOptions(),
 ]))),const SizedBox(height:12),
 if(widget.employees.isNotEmpty)DropdownButtonFormField<String>(initialValue:employee??'',isExpanded:true,decoration:InputDecoration(labelText:tr(context,'Assign employee (optional)')),items:[DropdownMenuItem(value:'',child:Tr('Unassigned')),for(final e in widget.employees)DropdownMenuItem(value:orderValue(e,'id'),child:Text(orderValue(e,'name')))],onChanged:(v)=>setState(()=>employee=v==''?null:v)),
 const SizedBox(height:12),
 field(total,'Total price',number:true),field(advance,'Advance payment',number:true),
 Wrap(spacing:8,children:[
   ActionChip(label:const Tr('No advance'),onPressed:()=>setState(()=>advance.text='0')),
   ActionChip(label:const Tr('Paid in full'),onPressed:parseOrderAmount(total.text)==null?null:()=>setState(()=>advance.text=total.text)),
 ]),
 if(problem==null)Card(child:Padding(padding:const EdgeInsets.all(16),child:pair('Balance',money(balance))))
 else if(total.text.isNotEmpty)Tr(problem!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
 ]else...[
 Wrap(spacing:8,runSpacing:4,children:[
   ActionChip(avatar:const Icon(Icons.straighten,size:18),label:const Tr('Change measurements or design'),onPressed:()=>setState(()=>step=0)),
   ActionChip(avatar:const Icon(Icons.edit_calendar_outlined,size:18),label:const Tr('Edit delivery and payment'),onPressed:()=>setState(()=>step=1)),
 ]),
 section(Icons.person_outline,'Customer',[
 pair('Customer',widget.customer),pair('Garment',tr(context,garment.text)),pair('Quantity',parseOrderQuantity(quantity.text).toString()),
 pair('Due',orderDate(due)),if(selectedEmployee!=null)pair('Employee',orderValue(selectedEmployee,'name')),
 pair('Fabric provider',tr(context,fabric)),if(colour.text.trim().isNotEmpty)pair('Fabric colour',colour.text.trim()),
 ]),
 if(widget.localOrder&&record!=null&&pieceCount(cardData)>1)
   PieceStrip(order:cardData,onTap:editPiece),
 section(Icons.straighten,'Measurements',[
 pair('Measurements',record==null?tr(context,'No measurements'):tr(context,'Measurements attached')),
 if(record!=null)Wrap(spacing:8,runSpacing:8,children:[for(final e in (record['values'] as Map? ?? {}).entries)Chip(label:Text('${measurementLabel(lang,e.key.toString())}: ${e.value}'))]),
 if(record!=null)Text('${tr(context,orderValue(record,'unit'))} · ${recordStamp(record)}'),
 ]),
 if(preferences.isNotEmpty)StylePreferences(lang:lang,values:preferences,readOnly:true,onEdit:()=>setState((){editingDesign=true;step=0;})),
 if(notes.text.trim().isNotEmpty)section(Icons.notes,'Instructions',[Text(notes.text)]),
 Card(color:const Color(0xff172d3c),child:Padding(padding:const EdgeInsets.all(20),child:DefaultTextStyle.merge(style:const TextStyle(color:Colors.white),child:Column(children:[
 pair('Total price',money(parseOrderAmount(total.text)??0)),
 pair('Advance payment',money(parseOrderAmount(advance.text)??0)),
 const Divider(color:Colors.white38),
 Row(children:[const Expanded(child:Tr('Balance',style:TextStyle(color:Colors.white))),Flexible(child:Text(money(balance),textDirection:TextDirection.ltr,style:const TextStyle(color:Color(0xff25d6b3),fontSize:24,fontWeight:FontWeight.bold)))]),
 ])))),

 ],
 ])),bottomNavigationBar:SafeArea(child:Padding(padding:const EdgeInsets.all(12),child:Row(children:[
 if(step>0)...[Expanded(child:OutlinedButton(onPressed:back,child:const Tr('Back'))),const SizedBox(width:12)],
 Expanded(child:FilledButton(onPressed:closing||measuring||!usableFitting(record)?null:proceed,child:closing?const SizedBox.square(dimension:20,child:CircularProgressIndicator(strokeWidth:2)):Tr(step==2?'Create order':step==0&&record!=null&&widget.measurementCard!=null?'Use these measurements':'Next')))
 ]))))));
 }
}

class ProductionProgress extends StatelessWidget{
 final String status;
 const ProductionProgress({super.key,required this.status});
 static const stages=['New','Assigned','Cutting','Stitching','Trouser stitching','Finishing','Quality check','Ready','Delivered'];
 @override Widget build(BuildContext context){
 final current=stages.indexOf(status);
 final colors=Theme.of(context).colorScheme;
 return Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
 const Tr('Production progress'),
 const SizedBox(height:8),
 if(current<0)Tr(status)else...[
 LinearProgressIndicator(value:(current+1)/stages.length,minHeight:8),
 const SizedBox(height:8),
 for(int i=0;i<stages.length;i++)Padding(padding:const EdgeInsets.symmetric(vertical:3),child:Row(children:[
 Icon(i<current?Icons.check_circle:i==current?Icons.radio_button_checked:Icons.radio_button_unchecked,color:i<=current?colors.primary:colors.outline,size:18),
 const SizedBox(width:8),Expanded(child:Tr(stages[i],style:TextStyle(fontWeight:i==current?FontWeight.bold:FontWeight.normal)))
 ])),
 ]
 ])));
 }
}


final _phoneFormatting = RegExp(r'[\s()+.\-\u200e\u200f]');

// Keep the stored spelling. Only compare canonical forms for search and warnings.
String phoneKey(String raw) {
  final digits = normalizeOrderNumber(raw).replaceAll(_phoneFormatting, '');
  if (!RegExp(r'^\d+$').hasMatch(digits)) return '';
  final afghan = RegExp(r'^(?:0093|93|0)(7\d{8})$').firstMatch(digits);
  return afghan == null ? digits : '0${afghan[1]}';
}

bool matchesPhone(String phone, String query) {
  final key = phoneKey(query);
  if (key.isEmpty) return false;
  return phoneKey(phone).contains(key) ||
      normalizeOrderNumber(phone).replaceAll(_phoneFormatting, '').contains(
          normalizeOrderNumber(query).replaceAll(_phoneFormatting, ''));
}

bool matchesCustomer(OrderRow customer, String query) {
  final term = normalizeOrderNumber(query).toLowerCase();
  if (term.isEmpty) return true;
  final name = normalizeOrderNumber(orderValue(customer, 'name'));
  if (name.toLowerCase().contains(term)) return true;
  return matchesPhone(orderValue(customer, 'phone'), term);
}

class WorkspaceSearchField extends StatefulWidget {
  const WorkspaceSearchField({
    super.key,
    required this.query,
    required this.hint,
    required this.onChanged,
  });

  final String query;
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  State<WorkspaceSearchField> createState() => _WorkspaceSearchFieldState();
}

class _WorkspaceSearchFieldState extends State<WorkspaceSearchField> {
  late final _controller = TextEditingController(text: widget.query);

  @override
  void didUpdateWidget(WorkspaceSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.query != _controller.text) _controller.text = widget.query;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _controller,
    onChanged: widget.onChanged,
    textInputAction: TextInputAction.search,
    decoration: InputDecoration(
      hintText: widget.hint,
      prefixIcon: const Icon(Icons.search),
      suffixIcon: _controller.text.isEmpty ? null : IconButton(
        tooltip: tr(context, 'Clear search'),
        icon: const Icon(Icons.clear),
        onPressed: () {
          _controller.clear();
          widget.onChanged('');
        },
      ),
    ),
  );
}
