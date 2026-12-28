import 'dart:convert';
import 'package:flutter/material.dart';

class StyleField {
 final String key;
 final List<String> labels;
 final Map<String,List<String>> choices;
 const StyleField(this.key,this.labels,this.choices);
}
const styleFields=<StyleField>[
 StyleField('fit',['Fit','اندازه / فټ','اندازه'],{
 'regular':['Regular','عادي','معمولی'],'loose':['Loose','ازاد','آزاد'],'fitted':['Fitted','تنګ','چسپان']}),
 StyleField('collar',['Collar','غاړه','یخن'],{
 'round':['Round','ګرده','گرد'],'stand':['Stand collar','ولاړه غاړه','یخن ایستاده'],'shirt':['Shirt collar','د کمیس غاړه','یخن پیراهن']}),
 StyleField('cuff',['Sleeve finish','د لستوڼي خوله','کف آستین'],{
 'plain':['Plain opening','ساده','ساده'],'button':['Button cuff','تڼۍ لرونکی','دکمه دار']}),
 StyleField('pockets',['Pockets','جېبونه','جیب‌ها'],{
 'none':['None','بې جېبه','بدون جیب'],'chest':['Chest','د سینې جېب','جیب سینه'],'side':['Side','د اړخ جېبونه','جیب بغل'],'both':['Chest and side','سینه او اړخ','سینه و بغل']}),
 StyleField('placket',['Placket','پټۍ','پټی'],{
 'plain':['Plain','ساده','ساده'],'hidden':['Hidden buttons','پټې تڼۍ','دکمه پنهان'],'decorated':['Decorated','سینګار شوې','تزئینی']}),
 StyleField('waistband',['Trouser waistband','د پرتوګ ملا','کمر تنبان'],{
 'drawstring':['Drawstring','پرتوګاښ','بند تنبان'],'elastic':['Elastic','کش','کش'],'fitted':['Fitted','فټ','اندازه']}),
];
int styleLanguage(String lang)=>lang=='ps'?1:lang=='fa'?2:0;
const styleMarker='[DOT Tailor styles v1] ';
class StyleNote {
 final String notes;
 final Map<String,String> preferences;
 const StyleNote(this.notes,this.preferences);
 factory StyleNote.decode(String raw){
   final lines=raw.split('\n');
   final last=lines.last;
   if(!last.startsWith(styleMarker))return StyleNote(raw,{});
   try {
     final obj=jsonDecode(last.substring(styleMarker.length));
     if(obj is! Map<String,dynamic>)return StyleNote(raw,{});
     final result=<String,String>{};
     for(final e in obj.entries){
       if(e.value is! String||!styleFields.any((f)=>f.key==e.key&&f.choices.containsKey(e.value)))return StyleNote(raw,{});
       result[e.key]=e.value as String;
     }
     return StyleNote(lines.take(lines.length-1).join('\n'),result);
   } on FormatException {return StyleNote(raw,{});}
 }
 String encode(){
   final clean=notes.trim();
   if(preferences.isEmpty)return clean;
   return [if(clean.isNotEmpty)clean,styleMarker+jsonEncode(preferences)].join('\n');
 }
 String summary([String lang='en']){
   final i=styleLanguage(lang);
   return styleFields.where((f)=>f.choices.containsKey(preferences[f.key])).map((f)=>'${f.labels[i]}: ${f.choices[preferences[f.key]]![i]}').join(' · ');
 }
 String display([String lang='en'])=>[if(summary(lang).isNotEmpty)summary(lang),if(notes.trim().isNotEmpty)notes].join('\n');
}
class StylePreferences extends StatelessWidget {
 final String lang;
 final Map<String,String> values;
 final void Function(String,String) onChanged;
 const StylePreferences({super.key,required this.lang,required this.values,required this.onChanged});
 @override Widget build(BuildContext context){
 final i=styleLanguage(lang);
 return Card(child:ExpansionTile(
   leading:const Icon(Icons.checkroom_outlined),
   title:Text(['Style preferences','د جامو بڼه','مدل لباس'][i]),
   subtitle:Text(values.isEmpty?['Optional · choose customer preferences','اختیاري','اختیاری'][i]:StyleNote('',values).summary(lang),maxLines:2,overflow:TextOverflow.ellipsis),
   childrenPadding:const EdgeInsets.fromLTRB(16,0,16,16),
   children:[for(final f in styleFields) Padding(padding:const EdgeInsets.only(top:10),child:DropdownButtonFormField<String>(
      key:ValueKey(f.key),initialValue:values[f.key]??'',isExpanded:true,
      decoration:InputDecoration(labelText:f.labels[i]),
      items:[DropdownMenuItem(value:'',child:Text(['Not specified','نه دی ټاکل شوی','تعیین نشده'][i])),for(final e in f.choices.entries)DropdownMenuItem(value:e.key,child:Text(e.value[i]))],
      onChanged:(v)=>onChanged(f.key,v??''),
   ))],
 ));
 }
}
