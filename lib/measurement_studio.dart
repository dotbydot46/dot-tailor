import 'package:flutter/material.dart';
import 'garment_preferences.dart';
import 'localisation.dart';

const tailorFields = [["qad","Shirt length","قد / اوږدوالی","قد"],["astin","Sleeve length","لستوڼی","آستین"],["shana","Shoulder width","اوږه","شانه"],["yakhan","Collar circumference","غاړه","یخن"],["sina","Chest","سینه","سینه"],["kamar","Waist width","ملا","کمر"],["baghal","Armhole depth","تخرګ","بغل"],["bazu","Upper arm circumference","مټ","بازو"],["mori_astin","Cuff opening","د لستوڼي خوله","موری آستین"],["daman","Bottom hem","لمن","دامن"],["patti","Placket length","پټۍ","پټی"],["chak","Side slit","چاک","چاک"],["partoog_qad","Trouser length","د پرتوګ قد","قد تنبان"],["pacha","Ankle flat width","پاېڅه","پاچه"],["asan","Rise","فاق / منځ","آسن"],["ran","Thigh width","ورون","ران"],["kamar_tunban","Waistband circumference","د پرتوګ ملا","کمر تنبان"]];
const measurementHelpLabels = <List<String>>[["د اوږې له پاسه تر لمنې","از بالای شانه تا پایین دامن"],["د اوږې له هډوکي تر مړوند","از استخوان شانه تا مچ"],["د شا له یوې اوږې تر بلې","از یک شانه تا شانه دیگر از پشت"],["د غاړې چاپېره اندازه","اندازه دور گردن"],["د سینې چاپېره یا هوار پلنوالی؛ طریقه ثبت کړئ","دور سینه یا عرض تخت؛ روش را ثبت کنید"],["د ملا پلنوالی","عرض کمر"],["د تخرګ ژوروالی","عمق حلقه آستین"],["د مټ چاپېره اندازه","اندازه دور بازو"],["د لستوڼي د خولې پلنوالی","عرض دهانه آستین"],["د کمیس د لمنې پلنوالی","عرض پایین پیراهن"],["د مخکینۍ پټۍ اوږدوالی","طول پټی جلوی پیراهن"],["له لمنې پورته د چاک لوړوالی","ارتفاع چاک از دامن به بالا"],["له ملا تر پاېڅې","از کمر تا پاچه"],["د پاېڅې هوار پلنوالی","عرض تخت پاچه"],["له ملا تر منځ پورې ژوروالی","عمق فاق از کمر تا نشیمن"],["د ورون پلنوالی","عرض ران"],["د پرتوګ د ملا چاپېره اندازه","اندازه دور کمر تنبان"]];
String measurementHelp(String lang,int index)=>lang=='en'?tailorFields[index][1]:measurementHelpLabels[index][lang=='ps'?0:1];
String measurementLabel(String lang,String key){
 for(final f in tailorFields){if(f[0]==key)return f[lang=='ps'?2:lang=='fa'?3:1];}
 return key;
}
// Keep the original stable database keys, even when the quick-card labels differ.
const quickMeasurements=[0,1,2,3,4,9,12,13];
const cardLabels={0:'قد',1:'استین',2:'تیره',3:'کالر',4:'چهاتي',9:'دامن',12:'شلوار',13:'پانچه'};
num? parseMeasurement(String raw){
 var value=raw.trim();
 const latin='0123456789',arabic='٠١٢٣٤٥٦٧٨٩',persian='۰۱۲۳۴۵۶۷۸۹';
 for(var i=0;i<10;i++){value=value.replaceAll(arabic[i],latin[i]).replaceAll(persian[i],latin[i]);}
 value=value.replaceAll('٫','.').replaceAll('⁄','/');
 const fractions={'½':' 1/2','¼':' 1/4','¾':' 3/4','⅛':' 1/8','⅜':' 3/8','⅝':' 5/8','⅞':' 7/8'};
 for(final e in fractions.entries){value=value.replaceAll(e.key,e.value);}
 value=value.trim();
 final match=RegExp(r'^(?:(\d+)\s+)?(\d+)\s*/\s*(\d+)$').firstMatch(value);
 if(match!=null){
   final whole=num.tryParse(match.group(1)??'0'),top=num.tryParse(match.group(2)!),bottom=num.tryParse(match.group(3)!);
   if(whole==null||top==null||bottom==null||bottom==0)return null;
   final n=whole+top/bottom;return n.isFinite&&n>0?n:null;
 }
 final n=num.tryParse(value);return n!=null&&n.isFinite&&n>0?n:null;
}
const guides = <List<double>>[
[150,40,150,260],[205,45,260,130],[100,42,200,42],[133,32,167,32],[100,92,200,92],[99,143,201,143],[102,44,102,96],[211,82,237,65],[235,147,263,130],[88,264,212,264],[150,49,150,112],[210,204,210,264],[75,38,94,264],[94,264,133,264],[150,38,150,139],[82,151,146,151],[75,38,225,38]];
class MeasurementStudio extends StatefulWidget {
 final String customer, unit, garment, notes;
 final Map old;
 final Future<Map<String,dynamic>> Function(Map<String,dynamic>)? onSave;
 const MeasurementStudio({super.key,this.onSave,required this.customer,required this.unit,required this.garment,required this.notes,required this.old});
 @override State<MeasurementStudio> createState()=>_StudioState();
}
class _StudioState extends State<MeasurementStudio> {
 late final Map<String,TextEditingController> inputs;
 late final TextEditingController notes,garment;
 final form=GlobalKey<FormState>();
 late final Map<String,String> preferences;
 String get lang=>LanguageScope.of(context); int selected=0; bool trousers=false,advanced=false,saving=false;
 String label(List<String> f)=>f[lang=='ps'?2:lang=='fa'?3:1];
 @override void initState(){super.initState();inputs={for(final f in tailorFields) f[0]:TextEditingController(text:widget.old[f[0]]?.toString()??''),for(final e in widget.old.entries) if(!tailorFields.any((f)=>f[0]==e.key)) e.key.toString():TextEditingController(text:e.value.toString())};final saved=StyleNote.decode(widget.notes);preferences=Map.of(saved.preferences);notes=TextEditingController(text:saved.notes);garment=TextEditingController(text:widget.garment);}
 @override void dispose(){for(final c in inputs.values){c.dispose();}notes.dispose();garment.dispose();super.dispose();}
 String? validate(String? v){if(v==null||v.trim().isEmpty)return null;return parseMeasurement(v)==null?tr(context,'Use a positive number'):null;}
 Future<void> save()async{if(saving||!(ModalRoute.of(context)?.isCurrent??false))return;if(!form.currentState!.validate())return;final values=<String,num>{};for(final e in inputs.entries){final v=e.value.text.trim();if(v.isEmpty)continue;if(validate(v)!=null){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Tr('Check all measurements before saving.')));return;}values[e.key]=parseMeasurement(v)!;}if(values.isEmpty||garment.text.trim().isEmpty){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Tr('Enter garment and at least one measurement')));return;}setState(()=>saving=true);
 FocusScope.of(context).unfocus();
 final data=<String,dynamic>{'values':values,'garment':garment.text.trim(),'notes':StyleNote(notes.text,preferences).encode()};
 try{
   final saved=widget.onSave==null?data:await widget.onSave!(data);
   if(mounted)Navigator.pop(context,saved);
 }catch(_){
   if(!mounted)return;
   setState(()=>saving=false);
   ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Tr('Measurement save failed')));
 }
 }
 Widget measurementInput(int i,{bool quick=false})=>Padding(padding:const EdgeInsets.only(top:10),child:TextFormField(
 key:ValueKey(tailorFields[i][0]),controller:inputs[tailorFields[i][0]],keyboardType:TextInputType.text,textDirection:TextDirection.ltr,
 onTap:()=>setState((){selected=i;trousers=i>=12;}),validator:validate,
 decoration:InputDecoration(labelText:quick&&lang=='ps'?cardLabels[i]:label(tailorFields[i]),
 helperText:quick?null:measurementHelp(lang,i),helperMaxLines:2,suffixText:tr(context,widget.unit),
 border:OutlineInputBorder(borderRadius:BorderRadius.circular(12)))));
 Widget quickGrid()=>LayoutBuilder(builder:(context,limits){
 final count=limits.maxWidth>=300?2:1;
 final width=(limits.maxWidth-(count-1)*10)/count;
 return Wrap(spacing:10,runSpacing:2,children:[
 for(final i in quickMeasurements)SizedBox(width:width,child:measurementInput(i,quick:true)),
 ]);
 });
 @override Widget build(BuildContext context)=>PopScope(canPop:!saving,child:AbsorbPointer(absorbing:saving,child:Scaffold(appBar:AppBar(title:const Tr('Measurement studio'),actions:const [LanguageMenu()]),bottomNavigationBar:SafeArea(child:Padding(padding:const EdgeInsets.all(12),child:FilledButton(onPressed:saving?null:save,child:saving?const SizedBox.square(dimension:20,child:CircularProgressIndicator(strokeWidth:2)):Tr(widget.old.isEmpty?'Save measurements':'Save new measurement version')))),body:Form(key:form,child:ListView(padding:const EdgeInsets.all(16),children:[
 Text(widget.customer,style:Theme.of(context).textTheme.headlineSmall),
 if(garment.text=='Perahan Tunban') InputDecorator(decoration:InputDecoration(labelText:tr(context,'Garment')),child:Tr(garment.text)) else TextField(controller:garment,decoration:InputDecoration(labelText:tr(context,'Garment'))),
 const SizedBox(height:12),
 Card(child:Column(children:[SizedBox(height:190,width:double.infinity,child:CustomPaint(painter:GarmentPainter(trousers,selected))),Text(lang=='ps'?(cardLabels[selected]??label(tailorFields[selected])):label(tailorFields[selected]),style:Theme.of(context).textTheme.titleMedium),Padding(padding:const EdgeInsets.fromLTRB(12,4,12,12),child:Text(measurementHelp(lang,selected),textAlign:TextAlign.center))])),
 Text('${tr(context,'Unit')}: ${tr(context,widget.unit)} · ${tr(context,'Keep the same measurement method for repeat orders.')}'),
 const SizedBox(height:12),
 Tr('Quick measurement card',style:Theme.of(context).textTheme.titleLarge),
 const Tr('Fractions accepted: 12½ or 12 1/2'),
 quickGrid(),
 TextButton.icon(onPressed:()=>setState(()=>advanced=!advanced),icon:Icon(advanced?Icons.expand_less:Icons.expand_more),label:const Tr('Advanced measurements')),
 if(advanced)for(final i in List.generate(tailorFields.length,(i)=>i).where((i)=>!quickMeasurements.contains(i)))measurementInput(i),
 const SizedBox(height:12),
 StylePreferences(lang:lang,values:preferences,initiallyExpanded:true,onChanged:(key,value)=>setState((){if(value.isEmpty){preferences.remove(key);}else{preferences[key]=value;}})),
 if(inputs.keys.any((k)=>!tailorFields.any((f)=>f[0]==k))) ...[const SizedBox(height:16),const Tr('Previous / custom measurements (preserved)'),for(final e in inputs.entries.where((e)=>!tailorFields.any((f)=>f[0]==e.key))) Padding(padding:const EdgeInsets.only(top:10),child:TextFormField(controller:e.value,validator:validate,keyboardType:TextInputType.text,textDirection:TextDirection.ltr,decoration:InputDecoration(labelText:measurementLabel(lang,e.key),suffixText:tr(context,widget.unit))))],
 const SizedBox(height:16),TextField(controller:notes,maxLines:3,decoration:InputDecoration(labelText:tr(context,'Notes / measurement method'))),
 const SizedBox(height:16),const Tr('Diagram is schematic. Confirm flat width versus circumference with your tailor before cutting fabric.')
 ])))));
}
class GarmentPainter extends CustomPainter {
 final bool trousers;final int selected;
 GarmentPainter(this.trousers,this.selected);
 @override void paint(Canvas canvas,Size size){final scale=(size.width/300).clamp(0.0,size.height/290).toDouble();canvas.translate((size.width-300*scale)/2,(size.height-290*scale)/2);canvas.scale(scale);final p=Path();final pts=trousers?[[75,38],[225,38],[232,90],[206,264],[167,264],[150,139],[133,264],[94,264],[68,90]]:[[100,42],[132,28],[150,48],[168,28],[200,42],[265,132],[235,150],[201,96],[212,264],[88,264],[99,96],[65,150],[35,132]];p.moveTo(pts.first[0].toDouble(),pts.first[1].toDouble());for(final v in pts.skip(1)){p.lineTo(v[0].toDouble(),v[1].toDouble());}p.close();canvas.drawPath(p,Paint()..color=const Color(0xffeaf5f2));canvas.drawPath(p,Paint()..color=const Color(0xff172d3c)..style=PaintingStyle.stroke..strokeWidth=2);for(int i=trousers?12:0;i<(trousers?17:12);i++){final g=guides[i];canvas.drawLine(Offset(g[0],g[1]),Offset(g[2],g[3]),Paint()..color=(i==selected?const Color(0xff106e68):const Color(0xffa3c7c1))..strokeWidth=(i==selected?4:1));}}
 @override bool shouldRepaint(GarmentPainter oldDelegate)=>oldDelegate.selected!=selected||oldDelegate.trousers!=trousers;
}
