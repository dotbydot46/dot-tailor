import 'dart:convert';

import 'package:flutter/material.dart';
import 'localisation.dart';

// Transparent WebP cropped from the approved 3D brand artwork.
// One shared mark for the whole Dot Academy product family.
final _mark = base64Decode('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');

class DotBrandLogo extends StatelessWidget {
  final String product;
  final double width, height;
  final bool? onDark;
  const DotBrandLogo({super.key,required this.product,this.width=244,this.height=62,this.onDark});
  @override Widget build(BuildContext context){
    final dark=onDark??(Theme.of(context).brightness==Brightness.dark);
    final pashto=product=='Tailor' && LanguageScope.of(context)=='ps';
    final name=pashto?'ټېلر':product;
    return Semantics(
      label:pashto?'ډاټ ټېلر':'Dot $product',image:true,
      child:ExcludeSemantics(child:SizedBox(width:width,height:height,
        child:Directionality(textDirection:TextDirection.ltr,
          child:FittedBox(fit:BoxFit.contain,alignment:Alignment.center,
            child:Row(mainAxisSize:MainAxisSize.min,children:[
              Image.memory(_mark,width:51,height:56,fit:BoxFit.contain,filterQuality:FilterQuality.high,matchTextDirection:false),
              const SizedBox(width:9),
              _BrandWord('Dot',colors:dark?const [Color(0xfff1faff),Color(0xffbad4e0)]:const [Color(0xff284b60),Color(0xff102936)]),
              const SizedBox(width:5),
              _BrandWord(name,colors:dark?const [Color(0xff60ecd5),Color(0xff20bba8)]:const [Color(0xff15988a),Color(0xff075d59)]),
            ])),
        ),
      )),
    );
  }
}

class _BrandWord extends StatelessWidget {
  final String word;
  final List<Color> colors;
  const _BrandWord(this.word,{required this.colors});
  @override Widget build(BuildContext context)=>ShaderMask(
    blendMode:BlendMode.srcIn,
    shaderCallback:(bounds)=>LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:colors).createShader(bounds),
    child:Text(word,textDirection:TextDirection.ltr,softWrap:false,textScaler:TextScaler.noScaling,
      style:const TextStyle(fontFamily:'Roboto',fontSize:43,fontWeight:FontWeight.w900,letterSpacing:-1.7,height:1.1,color:Colors.white)),
  );
}

/// Compatibility wrapper used throughout the app; compact headers sit on navy.
class DotTailorLogo extends StatelessWidget {
 final bool compact;
 const DotTailorLogo({super.key,this.compact=false});
 @override Widget build(BuildContext context)=>DotBrandLogo(
   product:'Tailor',width:compact?108:244,height:compact?30:62,onDark:compact?true:null,
 );
}

class DotAcademyFooter extends StatelessWidget {
 const DotAcademyFooter({super.key});
 @override Widget build(BuildContext context)=>Column(mainAxisSize:MainAxisSize.min,children:[
   const DotBrandLogo(product:'Academy',width:150,height:34),
   const SizedBox(height:5),
   SizedBox(height:24,child:Center(child:Text('Learn, Build and Teach',textDirection:TextDirection.ltr,textAlign:TextAlign.center,
     style:const TextStyle(fontSize:12,height:1.2)))),
 ]);
}
