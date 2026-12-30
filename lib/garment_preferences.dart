import 'dart:convert';
import 'package:flutter/material.dart';

class StyleField {
  final String key;
  final List<String> labels;
  final Map<String, List<String>> choices;
  const StyleField(this.key, this.labels, this.choices);
}

const styleFields = <StyleField>[
  StyleField('fit', [
    'Fit',
    'د جامو تنګوالی',
    'اندازه'
  ], {
    'regular': ['Regular', 'عادي', 'معمولی'],
    'loose': ['Loose', 'ازاد', 'آزاد'],
    'fitted': ['Fitted', 'تنګ', 'چسپان']
  }),
  StyleField('collar', [
    'Collar',
    'غاړه',
    'یخن'
  ], {
    'round': ['Round', 'ګرده', 'گرد'],
    'stand': ['Stand collar', 'ولاړه غاړه', 'یخن ایستاده'],
    'shirt': ['Shirt collar', 'د کمیس غاړه', 'یخن پیراهن'],
    'card_standard': ['Classic collar', 'ساده غاړه', 'یخن ساده'],
    'card_shahi': ['Shahi collar', 'شاهي غاړه', 'یخن شاهی'],
    'card_hindi': ['Hindi collar', 'هندي غاړه', 'یخن هندی'],
    'card_qasimi': ['Qasimi collar', 'قاسمي غاړه', 'یخن قاسمی']
  }),
  StyleField('cuff', [
    'Sleeve finish',
    'د لستوڼي خوله',
    'کف آستین'
  ], {
    'plain': ['Plain opening', 'ساده', 'ساده'],
    'button': ['Button cuff', 'تڼۍ لرونکی', 'دکمه دار'],
    'card_round': ['Round cuff', 'ګرده خوله', 'کف گرد'],
    'card_patti': ['Band cuff', 'پټۍ لرونکې خوله', 'کف نواردار'],
    'card_round_patti': ['Round band cuff', 'ګرده پټۍ', 'کف نواردار گرد']
  }),
  StyleField('pockets', [
    'Pockets',
    'جېبونه',
    'جیب‌ها'
  ], {
    'none': ['None', 'بې جېبه', 'بدون جیب'],
    'chest': ['Chest', 'د سینې جېب', 'جیب سینه'],
    'left': ['Left side pocket', 'کیڼ اړخ جېب', 'جیب سمت چپ'],
    'right': ['Right side pocket', 'ښي اړخ جېب', 'جیب سمت راست'],
    'side': ['Side', 'د اړخ جېبونه', 'جیب بغل'],
    'both': ['Chest and side', 'سینه او اړخ', 'سینه و بغل'],
    'card_double': ['Double pocket', 'دوه جېبونه', 'دو جیب']
  }),
  StyleField('placket', [
    'Placket',
    'پټۍ',
    'نوار پیش‌روی'
  ], {
    'plain': ['Plain', 'ساده', 'ساده'],
    'hidden': ['Hidden buttons', 'پټې تڼۍ', 'دکمه پنهان'],
    'decorated': ['Decorated', 'سینګار شوې', 'تزئینی'],
    'card_am': ['Standard band', 'عادي پټۍ', 'نوار معمولی'],
    'card_inch': ['Inch band', 'یو انچه پټۍ', 'نوار یک‌انچی'],
    'card_tri': ['Tri band', 'درې‌ګونې پټۍ', 'نوار سه‌گانه']
  }),
  StyleField('trouser_style', [
    'Trousers',
    'پرتوګ',
    'تنبان'
  ], {
    'normal': ['Normal trousers', 'عادي پرتوګ', 'تنبان معمولی'],
    'gibi': ['Gibi trousers', 'ګیبي پرتوګ', 'تنبان گیبی']
  }),
  StyleField('trouser_pocket', [
    'Trouser pocket',
    'د پرتوګ جېب',
    'جیب تنبان'
  ], {
    'yes': ['With pocket', 'جېب لرونکی', 'جیب‌دار'],
    'none': ['No pocket', 'بې جېبه', 'بدون جیب']
  }),
  StyleField('waistband', [
    'Trouser waistband',
    'د ملا ډول',
    'کمر تنبان'
  ], {
    'drawstring': ['Drawstring', 'پرتوګاښ', 'بند تنبان'],
    'elastic': ['Elastic', 'کش', 'کش'],
    'fitted': ['Fitted', 'برابره', 'اندازه']
  }),
  StyleField('hem', [
    'Hem',
    'لمن',
    'دامن'
  ], {
    'round': ['Rounded hem', 'ګرده لمن', 'دامن گرد'],
    'square': ['Square hem', 'څلورګوټې لمن', 'دامن چهارگوش']
  }),
  StyleField('sleeve', [
    'Sleeve style',
    'لستوڼی',
    'آستین'
  ], {
    'card_slit': ['Slit sleeve', 'چاک لرونکی لستوڼی', 'آستین چاک‌دار'],
    'card_closed': ['Closed sleeve', 'تړلی لستوڼی', 'آستین بسته'],
    'card_round': ['Round sleeve', 'ګرد لستوڼی', 'آستین گرد']
  }),
  StyleField('front_length', [
    'Card front options',
    'د پټۍ ډول',
    'نوع نوار'
  ], {
    'card_full': ['Full band', 'بشپړه پټۍ', 'نوار کامل'],
    'card_half': ['Half band', 'نیمه پټۍ', 'نوار نیمه'],
    'card_nim': ['Nim band', 'نیم بند', 'نیم‌بند']
  }),
  StyleField('thread', [
    'Thread option',
    'تار',
    'نخ'
  ], {
    'single': ['Single thread', 'سینګل تار', 'نخ یک‌لا'],
    'double': ['Double thread', 'ډبل تار', 'نخ دولا'],
    'shiny': ['Shiny thread', 'چمک تار', 'نخ براق']
  }),
  StyleField('stitch', [
    'Stitch option',
    'ګنډنه',
    'دوخت'
  ], {
    'single': ['Single stitch', 'یوه ګنډنه', 'دوخت یک‌ردیفه']
  }),
  StyleField('card_pattern', [
    'Card pattern',
    'د کارت نمونه',
    'الگوی کارت'
  ], {
    'arch': ['Card pattern A', 'د کارت نمونه الف', 'الگوی کارت الف'],
    'trouser': ['Card pattern B', 'د کارت نمونه ب', 'الگوی کارت ب']
  }),
];
int styleLanguage(String lang) => lang == 'ps'
    ? 1
    : lang == 'fa'
        ? 2
        : 0;
const styleMarker = '[DOT Tailor styles v1] ';

class StyleNote {
  final String notes;
  final Map<String, String> preferences;
  const StyleNote(this.notes, this.preferences);
  factory StyleNote.decode(String raw) {
    final lines = raw.split('\n');
    final last = lines.last;
    if (!last.startsWith(styleMarker)) return StyleNote(raw, {});
    try {
      final obj = jsonDecode(last.substring(styleMarker.length));
      if (obj is! Map<String, dynamic>) return StyleNote(raw, {});
      final result = <String, String>{};
      for (final e in obj.entries) {
        if (e.value is! String ||
            !styleFields
                .any((f) => f.key == e.key && f.choices.containsKey(e.value)))
          return StyleNote(raw, {});
        result[e.key] = e.value as String;
      }
      return StyleNote(lines.take(lines.length - 1).join('\n'), result);
    } on FormatException {
      return StyleNote(raw, {});
    }
  }
  String encode() {
    final clean = notes.trim();
    if (preferences.isEmpty) return clean;
    return [if (clean.isNotEmpty) clean, styleMarker + jsonEncode(preferences)]
        .join('\n');
  }

  String summary([String lang = 'en']) {
    final i = styleLanguage(lang);
    return styleFields
        .where((f) => f.choices.containsKey(preferences[f.key]))
        .map((f) => '${f.labels[i]}: ${f.choices[preferences[f.key]]![i]}')
        .join(' · ');
  }

  String display([String lang = 'en']) => [
        if (summary(lang).isNotEmpty) summary(lang),
        if (notes.trim().isNotEmpty) notes
      ].join('\n');
}

class StylePreferences extends StatelessWidget {
  final String lang;
  final Map<String, String> values;
  final void Function(String, String)? onChanged;
  final VoidCallback? onEdit;
  final bool readOnly, initiallyExpanded;
  const StylePreferences(
      {super.key,
      required this.lang,
      required this.values,
      this.onChanged,
      this.onEdit,
      this.readOnly = false,
      this.initiallyExpanded = false});

  @override
  Widget build(BuildContext context) {
    final i = styleLanguage(lang);
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final selected = styleFields
        .where((f) =>
            f.key != 'card_pattern' && f.choices.containsKey(values[f.key]))
        .toList();
    final title = ['Garment design', 'د جامو ډیزاین', 'طرح لباس'][i];
    final badge = Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
            color: c.primaryContainer, borderRadius: BorderRadius.circular(12)),
        child: Text('${selected.length}',
            style: t.labelLarge?.copyWith(color: c.onPrimaryContainer)));
    if (readOnly) {
      if (selected.isEmpty) return const SizedBox.shrink();
      return Card(
          child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
              child: Column(children: [
                Row(children: [
                  Icon(Icons.checkroom_outlined, color: c.primary),
                  const SizedBox(width: 8),
                  Expanded(child: Text(title, style: t.titleMedium)),
                  badge,
                  if (onEdit != null)
                    IconButton(
                        tooltip: [
                          'Edit design',
                          'ډیزاین سم کړئ',
                          'ویرایش طرح'
                        ][i],
                        onPressed: onEdit,
                        icon: const Icon(Icons.edit_outlined, size: 20))
                ]),
                const SizedBox(height: 8),
                _DesignGrid(minWidth: 134, limit: 3, children: [
                  for (final field in selected)
                    Container(
                        key:
                            ValueKey('style:${field.key}:${values[field.key]}'),
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                            color: c.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(color: c.outlineVariant)),
                        child: Row(children: [
                          SizedBox(
                              width: 43,
                              height: 40,
                              child: CustomPaint(
                                  painter: StyleSketch(field.key,
                                      values[field.key]!, c.primary))),
                          const SizedBox(width: 7),
                          Expanded(
                              child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Text(field.labels[i],
                                    style: t.labelSmall
                                        ?.copyWith(color: c.onSurfaceVariant)),
                                Text(field.choices[values[field.key]]![i],
                                    style: t.titleSmall
                                        ?.copyWith(fontWeight: FontWeight.w700))
                              ]))
                        ]))
                ])
              ])));
    }
    return Card(
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
            initiallyExpanded: initiallyExpanded,
            maintainState: true,
            shape: const Border(),
            collapsedShape: const Border(),
            tilePadding: const EdgeInsets.symmetric(horizontal: 12),
            leading: Icon(Icons.checkroom_outlined, color: c.primary),
            title: Row(children: [
              Expanded(child: Text(title, style: t.titleMedium)),
              badge
            ]),
            subtitle: selected.isEmpty
                ? Text(['Optional', 'اختیاري', 'اختیاری'][i],
                    style: t.bodySmall)
                : null,
            childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
            children: [_DesignChoices(studio: this)]));
  }
}

class _DesignGrid extends StatelessWidget {
  const _DesignGrid(
      {required this.minWidth, required this.limit, required this.children});
  final double minWidth;
  final int limit;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (ctx, box) {
        final scale = MediaQuery.textScalerOf(ctx).scale(14) / 14;
        final n = ((box.maxWidth + 8) / (minWidth * scale + 8))
            .floor()
            .clamp(1, limit);
        return Column(children: [
          for (int start = 0; start < children.length; start += n)
            Padding(
                padding: EdgeInsets.only(top: start == 0 ? 0 : 8),
                child: IntrinsicHeight(
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                      for (int j = 0; j < n; j++) ...[
                        if (j > 0) const SizedBox(width: 8),
                        Expanded(
                            child: start + j < children.length
                                ? children[start + j]
                                : const SizedBox.shrink())
                      ]
                    ])))
        ]);
      });
}

class _DesignChoices extends StatefulWidget {
  const _DesignChoices({required this.studio});
  final StylePreferences studio;
  @override
  State<_DesignChoices> createState() => _DesignChoicesState();
}

class _DesignChoicesState extends State<_DesignChoices> {
  int current = 0;
  static const groups = [
    (
      ['Shirt', 'کمیس', 'پیراهن'],
      ['fit', 'collar', 'hem'],
      Icons.checkroom_outlined
    ),
    (['Sleeves', 'لستوڼي', 'آستین'], ['sleeve', 'cuff'], Icons.straighten),
    (
      ['Front', 'مخ', 'پیش‌رو'],
      ['pockets', 'placket', 'front_length'],
      Icons.view_agenda_outlined
    ),
    (
      ['Finish', 'نور', 'سایر'],
      ['trouser_style', 'trouser_pocket', 'waistband', 'thread', 'stitch'],
      Icons.content_cut
    ),
  ];
  @override
  Widget build(BuildContext context) {
    final studio = widget.studio;
    final i = styleLanguage(studio.lang);
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final motion = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 170);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      DecoratedBox(
          decoration: BoxDecoration(
              color: c.surfaceContainerHighest.withAlpha(120),
              borderRadius: BorderRadius.circular(14)),
          child: Padding(
              padding: const EdgeInsets.all(4),
              child: _DesignGrid(minWidth: 56, limit: 4, children: [
                for (int k = 0; k < groups.length; k++)
                  Semantics(
                      selected: current == k,
                      button: true,
                      child: InkWell(
                          key: ValueKey('group:$k'),
                          borderRadius: BorderRadius.circular(11),
                          onTap: () => setState(() => current = k),
                          child: AnimatedContainer(
                              duration: motion,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 2, vertical: 8),
                              decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(11),
                                  color: current == k
                                      ? c.primary
                                      : Colors.transparent),
                              child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(groups[k].$3,
                                        size: 19,
                                        color: current == k
                                            ? c.onPrimary
                                            : c.onSurfaceVariant),
                                    const SizedBox(height: 4),
                                    Text(groups[k].$1[i],
                                        textAlign: TextAlign.center,
                                        style: t.labelMedium?.copyWith(
                                            color: current == k
                                                ? c.onPrimary
                                                : c.onSurfaceVariant))
                                  ]))))
              ]))),
      for (final key in groups[current].$2)
        group(styleFields.firstWhere((f) => f.key == key), i, c, t, motion),
      const SizedBox(height: 14),
      Text(
          [
            'Illustrations are guides. Confirm the details with your tailor.',
            'انځورونه یوازې د لارښوونې لپاره دي. له خیاط سره یې تایید کړئ.',
            'تصاویر راهنما هستند. جزئیات را با خیاط تأیید کنید.'
          ][i],
          style: t.bodySmall?.copyWith(color: c.onSurfaceVariant))
    ]);
  }

  Widget group(
      StyleField field, int i, ColorScheme c, TextTheme t, Duration motion) {
    final studio = widget.studio;
    final choice = studio.values[field.key];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 9),
          child: Row(children: [
            Expanded(
                child: Text(field.labels[i],
                    style:
                        t.titleSmall?.copyWith(fontWeight: FontWeight.w700))),
            if (choice != null)
              Flexible(
                  child: Text(field.choices[choice]?[i] ?? '',
                      style: t.labelMedium?.copyWith(color: c.primary)))
          ])),
      _DesignGrid(
          minWidth: 90,
          limit: field.choices.length.clamp(1, 4),
          children: [
            for (final e in field.choices.entries)
              Builder(builder: (context) {
                final active = choice == e.key;
                return Semantics(
                    selected: active,
                    button: true,
                    child: InkWell(
                        key: ValueKey('style:${field.key}:${e.key}'),
                        borderRadius: BorderRadius.circular(14),
                        onTap: studio.onChanged == null
                            ? null
                            : () => studio.onChanged!(
                                field.key, active ? '' : e.key),
                        child: AnimatedContainer(
                            duration: motion,
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                                gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: active
                                        ? [
                                            c.primaryContainer,
                                            c.primaryContainer.withAlpha(105)
                                          ]
                                        : [c.surface, c.surfaceContainerLow]),
                                boxShadow: active
                                    ? [
                                        BoxShadow(
                                            color: c.primary.withAlpha(32),
                                            blurRadius: 10,
                                            offset: const Offset(0, 4))
                                      ]
                                    : [],
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                    color:
                                        active ? c.primary : c.outlineVariant,
                                    width: active ? 1.6 : 1)),
                            child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Stack(children: [
                                    AnimatedScale(
                                        scale: active ? 1.08 : 1,
                                        duration: motion,
                                        child: SizedBox(
                                            height: 60,
                                            width: double.infinity,
                                            child: CustomPaint(
                                                painter: StyleSketch(
                                                    field.key,
                                                    e.key,
                                                    active
                                                        ? c.primary
                                                        : c.onSurfaceVariant)))),
                                    if (active)
                                      PositionedDirectional(
                                          top: 0,
                                          end: 0,
                                          child: Icon(Icons.check_circle,
                                              size: 16, color: c.primary))
                                  ]),
                                  Text(e.value[i],
                                      textAlign: TextAlign.center,
                                      style: t.labelMedium?.copyWith(
                                          fontWeight: active
                                              ? FontWeight.bold
                                              : FontWeight.w500,
                                          color:
                                              active ? c.primary : c.onSurface))
                                ]))));
              })
          ])
    ]);
  }
}

class StyleSketch extends CustomPainter {
  final String group, choice;
  final Color color;
  StyleSketch(this.group, this.choice, this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final scale = (size.width / 100).clamp(0.0, size.height / 70).toDouble();
    canvas.translate(
        (size.width - 100 * scale) / 2, (size.height - 70 * scale) / 2);
    canvas.scale(scale);
    final pen = Paint()
      ..color = color
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final fill = Paint()
      ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withAlpha(120),
            color.withAlpha(20),
            color.withAlpha(85),
            color.withAlpha(38)
          ],
          stops: const [
            0,
            .38,
            .7,
            1
          ]).createShader(const Rect.fromLTWH(12, 8, 76, 54));
    void shape(Path p) {
      canvas.drawShadow(p, const Color(0x77213947), 3, false);
      canvas.drawPath(p, fill);
      canvas.drawPath(p, pen);
    }

    void line(double a, double b, double c, double d) =>
        canvas.drawLine(Offset(a, b), Offset(c, d), pen);
    void rect(double a, double b, double c, double d) {
      final r = Rect.fromLTRB(a, b, c, d);
      canvas.drawRect(r, fill);
      canvas.drawRect(r, pen);
    }

    void dot(double x, double y) =>
        canvas.drawCircle(Offset(x, y), 2.7, Paint()..color = color);
    switch (group) {
      case 'collar':
        shape(Path()
          ..moveTo(6, 58)
          ..lineTo(10, 29)
          ..lineTo(32, 18)
          ..quadraticBezierTo(50, 10, 68, 18)
          ..lineTo(90, 29)
          ..lineTo(94, 58));
        if (choice == 'shirt' ||
            choice == 'card_standard' ||
            choice == 'card_shahi') {
          shape(Path()
            ..moveTo(32, 18)
            ..lineTo(36, 9)
            ..lineTo(64, 9)
            ..lineTo(68, 18)
            ..lineTo(63, choice == 'card_shahi' ? 43 : 35)
            ..lineTo(50, 25)
            ..lineTo(37, choice == 'card_shahi' ? 43 : 35)
            ..close());
          line(32, 18, 50, 25);
          line(50, 25, 68, 18);
          if (choice == 'card_standard') {
            dot(38, 30);
            dot(62, 30);
          }
        } else if (choice == 'round') {
          shape(Path()
            ..moveTo(32, 18)
            ..cubicTo(32, 46, 68, 46, 68, 18));
        } else {
          final h = choice == 'stand' ? 7.0 : 13.0;
          shape(Path()
            ..moveTo(31, h)
            ..quadraticBezierTo(50, h + 7, 69, h)
            ..lineTo(69, 20)
            ..quadraticBezierTo(50, 33, 31, 20)
            ..close());
          if (choice == 'card_qasimi') {
            for (double x = 37; x < 66; x += 6) {
              line(x, 18, x - 3, 22);
            }
          }
          if (choice == 'card_hindi') {
            line(45, 17, 50, 26);
            line(55, 17, 50, 26);
          }
        }
        rect(46, choice == 'round' ? 39 : 27, 54, 60);
        dot(50, 44);
        dot(50, 54);
        break;
      case 'sleeve':
        canvas.drawCircle(const Offset(50, 32), 23, pen);
        if (choice == 'card_slit') {
          line(50, 55, 50, 32);
          line(57, 54, 57, 37);
        } else if (choice == 'card_closed') {
          line(28, 32, 72, 32);
          dot(62, 36);
        }
        break;
      case 'cuff':
        if (choice == 'card_round' || choice == 'card_round_patti') {
          shape(Path()
            ..moveTo(25, 10)
            ..lineTo(75, 10)
            ..lineTo(75, 43)
            ..quadraticBezierTo(75, 59, 58, 59)
            ..lineTo(42, 59)
            ..quadraticBezierTo(25, 59, 25, 43)
            ..close());
        } else {
          rect(24, 12, 76, 52);
        }
        if (choice.contains('patti')) {
          rect(65, 8, 80, 64);
          dot(72, 54);
        } else if (choice == 'button') {
          line(24, 37, 76, 37);
          dot(65, 45);
        }
        break;
      case 'hem':
        if (choice == 'round') {
          shape(Path()
            ..moveTo(20, 8)
            ..lineTo(16, 42)
            ..cubicTo(16, 68, 84, 68, 84, 42)
            ..lineTo(80, 8));
        } else {
          rect(20, 8, 80, 62);
        }
        break;
      case 'pockets':
        if (choice == 'none') {
          canvas.drawCircle(const Offset(50, 35), 20, pen);
          line(36, 49, 64, 21);
        } else if (choice == 'left' || choice == 'right') {
          final x = choice == 'left' ? 62.0 : 16.0;
          line(12, 10, 88, 10);
          line(12, 10, 12, 60);
          line(88, 10, 88, 60);
          shape(Path()
            ..moveTo(x, 19)
            ..relativeLineTo(22, 0)
            ..relativeLineTo(0, 25)
            ..relativeLineTo(-11, 7)
            ..relativeLineTo(-11, -7)
            ..close());
          line(x, 25, x + 22, 25);
        } else if (choice == 'side' || choice == 'both') {
          line(22, 9, 18, 60);
          line(78, 9, 82, 60);
          line(21, 24, 34, 41);
          line(79, 24, 66, 41);
          if (choice == 'both') rect(54, 10, 70, 24);
        } else if (choice == 'card_double') {
          rect(12, 15, 45, 55);
          rect(55, 15, 88, 55);
        } else {
          shape(Path()
            ..moveTo(26, 14)
            ..lineTo(74, 14)
            ..lineTo(74, 45)
            ..lineTo(50, 59)
            ..lineTo(26, 45)
            ..close());
          line(26, 22, 74, 22);
        }
        break;
      case 'placket':
        final w = choice == 'card_inch'
            ? 15.0
            : choice == 'card_tri'
                ? 26.0
                : 20.0;
        rect(50 - w / 2, 5, 50 + w / 2, 65);
        if (choice == 'hidden') {
          line(47, 8, 47, 62);
        } else if (choice == 'decorated') {
          for (int j = 0; j < 4; j++) {
            final y = 10 + j * 13.0;
            line(42, y, 58, y + 10);
            line(58, y, 42, y + 10);
          }
        } else {
          for (int j = 0; j < 5; j++) {
            dot(50, 12 + j * 11.0);
          }
        }
        break;
      case 'front_length':
        rect(15, 24, 85, 46);
        line(
            20,
            35,
            choice == 'card_full'
                ? 80
                : choice == 'card_half'
                    ? 50
                    : 60,
            35);
        break;
      case 'trouser_style':
      case 'trouser_pocket':
      case 'waistband':
      case 'card_pattern':
        if (choice == 'arch') {
          shape(Path()
            ..moveTo(23, 62)
            ..lineTo(23, 27)
            ..quadraticBezierTo(23, 8, 50, 8)
            ..quadraticBezierTo(77, 8, 77, 27)
            ..lineTo(77, 62)
            ..close());
          line(23, 30, 77, 30);
        } else {
          shape(Path()
            ..moveTo(18, 10)
            ..lineTo(82, 10)
            ..lineTo(82, 62)
            ..lineTo(65, 62)
            ..lineTo(50, 30)
            ..lineTo(35, 62)
            ..lineTo(18, 62)
            ..close());
          if (group == 'trouser_style' || group == 'trouser_pocket') {
            line(18, 17, 82, 17);
            if (choice == 'gibi') {
              for (final x in [28.0, 36.0, 64.0, 72.0]) {
                line(x, 17, x + (x < 50 ? -4 : 4), 46);
              }
            }
            if (choice == 'yes') {
              rect(59, 21, 77, 39);
              line(59, 26, 77, 26);
            }
            if (choice == 'none') {
              line(59, 21, 77, 39);
              line(77, 21, 59, 39);
            }
          }
          if (group == 'waistband') {
            line(18, 18, 82, 18);
            if (choice == 'drawstring') {
              line(50, 18, 43, 28);
              line(50, 18, 57, 28);
            } else if (choice == 'elastic') {
              for (double x = 22; x < 81; x += 5) {
                line(x, 10, x - 2, 18);
              }
            } else {
              dot(50, 14);
              line(50, 18, 50, 29);
            }
          }
        }
        break;
      case 'thread':
      case 'stitch':
        for (int j = 0; j < 5; j++) {
          line(12 + j * 15.0, 35, 21 + j * 15.0, 35);
        }
        if (group == 'thread' && choice == 'double') {
          for (int j = 0; j < 5; j++) {
            line(12 + j * 15.0, 45, 21 + j * 15.0, 45);
          }
        }
        if (group == 'thread' && choice == 'shiny') {
          line(50, 12, 50, 24);
          line(44, 18, 56, 18);
        }
        break;
      default:
        final x = choice == 'loose'
            ? 19.0
            : choice == 'fitted'
                ? 32.0
                : 26.0;
        shape(Path()
          ..moveTo(40, 7)
          ..quadraticBezierTo(50, 22, 60, 7)
          ..lineTo(76, 13)
          ..lineTo(94, 32)
          ..lineTo(82, 42)
          ..lineTo(72, 30)
          ..quadraticBezierTo(100 - x, 48, 100 - x, 63)
          ..lineTo(x, 63)
          ..quadraticBezierTo(x, 48, 28, 30)
          ..lineTo(18, 42)
          ..lineTo(6, 32)
          ..lineTo(24, 13)
          ..close());
        line(50, 15, 50, 32);
        line(x, 58, 100 - x, 58);
        break;
    }
  }

  @override
  bool shouldRepaint(StyleSketch old) =>
      old.group != group || old.choice != choice || old.color != color;
}
