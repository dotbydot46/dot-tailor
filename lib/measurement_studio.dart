import 'package:flutter/foundation.dart' show mapEquals;
import 'draft_guard.dart';
import 'package:flutter/material.dart';
import 'garment_preferences.dart';
import 'localisation.dart';

const tailorFields = [
  ["qad", "Shirt length", "د کمیس اوږدوالی", "قد پیراهن"],
  ["astin", "Sleeve length", "لستوڼی", "آستین"],
  ["shana", "Shoulder width", "اوږه", "شانه"],
  ["yakhan", "Collar circumference", "غاړه", "یخن"],
  ["sina", "Chest", "سینه", "سینه"],
  ["kamar", "Waist width", "ملا", "کمر"],
  ["baghal", "Armhole depth", "تخرګ", "بغل"],
  ["bazu", "Upper arm circumference", "مټ", "بازو"],
  ["mori_astin", "Cuff opening", "د لستوڼي خوله", "موری آستین"],
  ["daman", "Bottom hem", "لمن", "دامن"],
  ["patti", "Placket length", "پټۍ", "نوار پیش‌روی"],
  ["chak", "Side slit", "چاک", "چاک"],
  ["partoog_qad", "Trouser length", "د پرتوګ اوږدوالی", "قد تنبان"],
  ["pacha", "Ankle flat width", "پایڅه", "پاچه"],
  ["asan", "Rise", "د منځ ژوروالی", "آسن"],
  ["ran", "Thigh width", "ورون", "ران"],
  ["kamar_tunban", "Waistband circumference", "د پرتوګ ملا", "کمر تنبان"]
];
const measurementHelpLabels = <List<String>>[
  ["د اوږې له پاسه تر لمنې", "از بالای شانه تا پایین دامن"],
  ["د اوږې له هډوکي تر مړوند", "از استخوان شانه تا مچ"],
  ["د شا له یوې اوږې تر بلې", "از یک شانه تا شانه دیگر از پشت"],
  ["د غاړې چاپېره اندازه", "اندازه دور گردن"],
  [
    "د سینې چاپېره یا هوار پلنوالی؛ طریقه ثبت کړئ",
    "دور سینه یا عرض تخت؛ روش را ثبت کنید"
  ],
  ["د ملا پلنوالی", "عرض کمر"],
  ["د تخرګ ژوروالی", "عمق حلقه آستین"],
  ["د مټ چاپېره اندازه", "اندازه دور بازو"],
  ["د لستوڼي د خولې پلنوالی", "عرض دهانه آستین"],
  ["د کمیس د لمنې پلنوالی", "عرض پایین پیراهن"],
  ["د مخکینۍ پټۍ اوږدوالی", "طول نوار پیش‌روی پیراهن"],
  ["له لمنې پورته د چاک لوړوالی", "ارتفاع چاک از دامن به بالا"],
  ["له ملا تر پایڅې", "از کمر تا پاچه"],
  ["د پایڅې هوار پلنوالی", "عرض تخت پاچه"],
  ["له ملا تر منځ پورې ژوروالی", "عمق فاق از کمر تا نشیمن"],
  ["د ورون پلنوالی", "عرض ران"],
  ["د پرتوګ د ملا چاپېره اندازه", "اندازه دور کمر تنبان"]
];
String measurementHelp(String lang, int index) => lang == 'en'
    ? const [
        'Shoulder to hem',
        'Shoulder bone to wrist',
        'Across the back from shoulder to shoulder',
        'Around the base of the neck',
        'Measure flat or around and note the method',
        'Across the waist',
        'Shoulder to underarm',
        'Around the upper arm',
        'Across the open cuff',
        'Across the bottom edge',
        'Down the front opening',
        'From hem to top of slit',
        'Waistband to ankle',
        'Across one trouser opening',
        'Waistband to crotch',
        'Across the thigh',
        'Around the waistband'
      ][index]
    : measurementHelpLabels[index][lang == 'ps' ? 0 : 1];
String measurementLabel(String lang, String key) {
  const legacy = {
    'Neck': 'yakhan',
    'Shoulder': 'shana',
    'Waist': 'kamar',
    'Arm circumference': 'bazu',
    'Cuff': 'mori_astin',
    'Thigh': 'ran',
    'Ankle': 'pacha',
  };
  for (final f in tailorFields) {
    if (f[0] == (legacy[key] ?? key) || f[1] == key)
      return f[lang == 'ps'
          ? 2
          : lang == 'fa'
              ? 3
              : 1];
  }
  return const {'Hip', 'Knee', 'Inside leg'}.contains(key)
      ? translate(lang, key)
      : key;
}

// Quick entry and printed cards share the same field names and storage keys.
const quickMeasurements = [0, 1, 2, 3, 4, 9, 12, 13];
num? parseMeasurement(String raw) {
  var value = raw.trim();
  const latin = '0123456789', arabic = '٠١٢٣٤٥٦٧٨٩', persian = '۰۱۲۳۴۵۶۷۸۹';
  for (var i = 0; i < 10; i++) {
    value =
        value.replaceAll(arabic[i], latin[i]).replaceAll(persian[i], latin[i]);
  }
  value = value.replaceAll('٫', '.').replaceAll('⁄', '/');
  const fractions = {
    '½': ' 1/2',
    '¼': ' 1/4',
    '¾': ' 3/4',
    '⅛': ' 1/8',
    '⅜': ' 3/8',
    '⅝': ' 5/8',
    '⅞': ' 7/8'
  };
  for (final e in fractions.entries) {
    value = value.replaceAll(e.key, e.value);
  }
  value = value.trim();
  final match = RegExp(r'^(?:(\d+)\s+)?(\d+)\s*/\s*(\d+)$').firstMatch(value);
  if (match != null) {
    final whole = num.tryParse(match.group(1) ?? '0'),
        top = num.tryParse(match.group(2)!),
        bottom = num.tryParse(match.group(3)!);
    if (whole == null || top == null || bottom == null || bottom == 0)
      return null;
    final n = whole + top / bottom;
    return n.isFinite && n > 0 ? n : null;
  }
  final n = num.tryParse(value);
  return n != null && n.isFinite && n > 0 ? n : null;
}

const guides = <List<double>>[
  [122, 34, 122, 264],
  [205, 45, 260, 130],
  [100, 42, 200, 42],
  [133, 32, 167, 32],
  [100, 92, 200, 92],
  [99, 143, 201, 143],
  [102, 44, 102, 96],
  [211, 82, 237, 65],
  [235, 147, 263, 130],
  [88, 264, 212, 264],
  [150, 49, 150, 112],
  [210, 204, 210, 264],
  [75, 38, 94, 264],
  [94, 264, 133, 264],
  [150, 38, 150, 139],
  [82, 151, 146, 151],
  [75, 38, 225, 38]
];

class MeasurementStudio extends StatefulWidget {
  final String customer, unit, garment, notes;
  final Map old;
  final bool lockGarment;
  final Future<Map<String, dynamic>> Function(Map<String, dynamic>)? onSave;
  const MeasurementStudio(
      {super.key,
      this.onSave,
      this.lockGarment = false,
      required this.customer,
      required this.unit,
      required this.garment,
      required this.notes,
      required this.old});
  @override
  State<MeasurementStudio> createState() => _StudioState();
}

class _StudioState extends State<MeasurementStudio> {
  late final Map<String, TextEditingController> inputs;
  late final TextEditingController notes, garment;
  final form = GlobalKey<FormState>();
  late final Map<String, String> preferences;
  String get lang => LanguageScope.of(context);
  int selected = 0;
  bool trousers = false, advanced = false, saving = false;
  String label(List<String> f) => f[lang == 'ps'
      ? 2
      : lang == 'fa'
          ? 3
          : 1];
  @override
  void initState() {
    super.initState();
    inputs = {
      for (final f in tailorFields)
        f[0]: TextEditingController(text: widget.old[f[0]]?.toString() ?? ''),
      for (final e in widget.old.entries)
        if (!tailorFields.any((f) => f[0] == e.key))
          e.key.toString(): TextEditingController(text: e.value.toString())
    };
    final saved = StyleNote.decode(widget.notes);
    preferences = Map.of(saved.preferences);
    notes = TextEditingController(text: saved.notes);
    garment = TextEditingController(text: widget.garment);
    original = draft;
  }

  late final Map<String, String> original;
  Map<String, String> get draft => {
        'notes': notes.text,
        'garment': garment.text,
        for (final e in inputs.entries) 'measurement-${e.key}': e.value.text,
        for (final e in preferences.entries) 'style-${e.key}': e.value,
      };

  void handleBack(bool popped, Object? result) {
    if (!popped && !saving) {
      leaveDraft(context, changed: !mapEquals(original, draft));
    }
  }

  @override
  void dispose() {
    for (final c in inputs.values) {
      c.dispose();
    }
    notes.dispose();
    garment.dispose();
    super.dispose();
  }

  String? validate(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    return parseMeasurement(v) == null
        ? tr(context, 'Use a positive number')
        : null;
  }

  Future<void> save() async {
    if (saving || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
    if (!form.currentState!.validate()) return;
    final values = <String, num>{};
    for (final e in inputs.entries) {
      final v = e.value.text.trim();
      if (v.isEmpty) continue;
      if (validate(v) != null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Tr('Check all measurements before saving.')));
        return;
      }
      values[e.key] = parseMeasurement(v)!;
    }
    if (values.isEmpty || garment.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Tr('Enter garment and at least one measurement')));
      return;
    }
    setState(() => saving = true);
    FocusScope.of(context).unfocus();
    final data = <String, dynamic>{
      'values': values,
      'garment': garment.text.trim(),
      'notes': StyleNote(notes.text, preferences).encode()
    };
    try {
      final saved = widget.onSave == null ? data : await widget.onSave!(data);
      if (mounted) Navigator.pop(context, saved);
    } catch (_) {
      if (!mounted) return;
      setState(() => saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Tr('Measurement save failed')));
    }
  }

  String fieldName(int i) => label(tailorFields[i]);
  Widget measurementInput(int i, {bool quick = false}) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Focus(
          onFocusChange: (active) {
            if (active && mounted)
              setState(() {
                selected = i;
                trousers = i >= 12;
              });
          },
          child: TextFormField(
              key: ValueKey(tailorFields[i][0]),
              controller: inputs[tailorFields[i][0]],
              keyboardType: TextInputType.text,
              textDirection: TextDirection.ltr,
              textInputAction: (i == 13 && !advanced) || i == 16
                  ? TextInputAction.done
                  : TextInputAction.next,
              onChanged: (_) => setState(() {}),
              validator: validate,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                  labelText: fieldName(i),
                  isDense: true,
                  errorMaxLines: 2,
                  floatingLabelStyle: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                  contentPadding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
                  helperText: quick ? null : measurementHelp(lang, i),
                  helperMaxLines: 3,
                  filled: true,
                  fillColor: selected == i
                      ? Theme.of(context)
                          .colorScheme
                          .primaryContainer
                          .withValues(alpha: .35)
                      : Theme.of(context).colorScheme.surface,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14))))));
  Widget quickGrid() => LayoutBuilder(builder: (context, limits) {
        final count =
            limits.maxWidth >= MediaQuery.textScalerOf(context).scale(680)
                ? 4
                : limits.maxWidth >= MediaQuery.textScalerOf(context).scale(288)
                    ? 2
                    : 1;
        final width = (limits.maxWidth - (count - 1) * 10) / count;
        return Wrap(spacing: 10, runSpacing: 4, children: [
          for (final i in quickMeasurements)
            SizedBox(width: width, child: measurementInput(i, quick: true)),
        ]);
      });
  Widget advancedGrid() {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    Widget group(String title, IconData icon, List<int> fields) {
      final count = fields
          .where(
              (i) => parseMeasurement(inputs[tailorFields[i][0]]!.text) != null)
          .length;
      return Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
          decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              border: Border.all(
                  color: fields.contains(selected)
                      ? colors.primary
                      : colors.outlineVariant),
              borderRadius: BorderRadius.circular(16)),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Icon(icon, size: 20, color: colors.primary),
              const SizedBox(width: 8),
              Expanded(
                  child: Tr(title,
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.bold))),
              if (count == 3)
                Icon(Icons.check_circle, size: 18, color: colors.primary)
              else
                Text('$count / 3',
                    textDirection: TextDirection.ltr,
                    style: theme.textTheme.labelMedium
                        ?.copyWith(color: colors.primary))
            ]),
            LayoutBuilder(builder: (_, box) {
              final cols = (box.maxWidth / (200 * scale)).floor().clamp(1, 3);
              return Wrap(spacing: 10, runSpacing: 4, children: [
                for (final i in fields)
                  SizedBox(
                      width: (box.maxWidth - 10 * (cols - 1)) / cols,
                      child: Tooltip(
                          message: measurementHelp(lang, i),
                          child: measurementInput(i, quick: true)))
              ]);
            })
          ]));
    }

    return LayoutBuilder(builder: (_, box) {
      final across = box.maxWidth >= 740 * scale;
      return Wrap(spacing: 12, runSpacing: 12, children: [
        for (final section in [
          group('Shirt details', Icons.checkroom_outlined, [5, 10, 11]),
          group('Sleeve details', Icons.straighten_rounded, [6, 7, 8]),
          group('Trouser details', Icons.content_cut_rounded, [14, 15, 16])
        ])
          SizedBox(
              width: across ? (box.maxWidth - 24) / 3 : box.maxWidth,
              child: section)
      ]);
    });
  }

  Widget guide(bool wide) {
    final t = Theme.of(context).textTheme;
    final value = inputs[tailorFields[selected][0]]!.text.trim();
    return Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xff142f41), Color(0xff096c65)])),
        child: Flex(
            direction: wide ? Axis.vertical : Axis.horizontal,
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox.square(
                  dimension: wide
                      ? 242
                      : MediaQuery.sizeOf(context).width < 350
                          ? 90
                          : 118,
                  child: RepaintBoundary(
                      child: TweenAnimationBuilder<double>(
                          key: ValueKey('guide-$selected'),
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 320),
                          curve: Curves.easeOutCubic,
                          tween: Tween(begin: 0.0, end: 1.0),
                          builder: (_, v, __) => CustomPaint(
                              painter:
                                  GarmentPainter(trousers, selected, v))))),
              const SizedBox(width: 12, height: 12),
              Flexible(
                  fit: FlexFit.loose,
                  child: AnimatedSwitcher(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 180),
                      child: Column(
                          key: ValueKey(selected),
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(fieldName(selected),
                                style: t.titleLarge?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text(measurementHelp(lang, selected),
                                style: t.bodyMedium
                                    ?.copyWith(color: const Color(0xffdbf6f1))),
                            const SizedBox(height: 8),
                            Wrap(
                                spacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  const Icon(Icons.straighten_rounded,
                                      color: Color(0xff98efdc), size: 19),
                                  if (value.isNotEmpty)
                                    Text(value,
                                        textDirection: TextDirection.ltr,
                                        style: t.titleMedium
                                            ?.copyWith(color: Colors.white)),
                                  Tr(widget.unit,
                                      style: t.labelLarge?.copyWith(
                                          color: const Color(0xff98efdc)))
                                ])
                          ])))
            ]));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final filled = quickMeasurements
        .where(
            (i) => parseMeasurement(inputs[tailorFields[i][0]]!.text) != null)
        .length;
    return PopScope(
        canPop: false,
        onPopInvokedWithResult: handleBack,
        child: AbsorbPointer(
            absorbing: saving,
            child: Scaffold(
                appBar: AppBar(
                    title: const Tr('Measurement studio'),
                    actions: const [LanguageMenu()]),
                bottomNavigationBar: Padding(
                    padding: EdgeInsets.only(
                        bottom: MediaQuery.viewInsetsOf(context).bottom),
                    child: SafeArea(
                        child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: FilledButton(
                                onPressed: saving ? null : save,
                                child: saving
                                    ? const SizedBox.square(
                                        dimension: 20,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2))
                                    : Tr(widget.old.isEmpty
                                        ? 'Save measurements'
                                        : 'Save new measurement version'))))),
                body: Form(
                    key: form,
                    child: LayoutBuilder(builder: (context, bounds) {
                      final wide = bounds.maxWidth >= 850;
                      final guideWidth = wide
                          ? (bounds.maxWidth * .29).clamp(265.0, 380.0)
                          : bounds.maxWidth;
                      final guideHeight = wide
                          ? bounds.maxHeight
                          : (bounds.maxHeight * .31).clamp(0.0, 158.0);
                      return Flex(
                          direction: wide ? Axis.horizontal : Axis.vertical,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                                width: guideWidth,
                                height: guideHeight,
                                child: Padding(
                                    padding: const EdgeInsets.all(8),
                                    child: Align(
                                        alignment: Alignment.topCenter,
                                        child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: SizedBox(
                                                width: guideWidth - 16,
                                                child: guide(wide)))))),
                            Expanded(
                                child: ListView(
                                    keyboardDismissBehavior:
                                        ScrollViewKeyboardDismissBehavior
                                            .onDrag,
                                    padding: const EdgeInsets.all(16),
                                    children: [
                                  Row(children: [
                                    CircleAvatar(
                                        backgroundColor: c.primaryContainer,
                                        child: Icon(Icons.person_outline,
                                            color: c.onPrimaryContainer)),
                                    const SizedBox(width: 12),
                                    Expanded(
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                          Text(widget.customer,
                                              style: t.titleLarge?.copyWith(
                                                  fontWeight: FontWeight.bold)),
                                          if (widget.garment ==
                                              'Perahan Tunban')
                                            Tr(widget.garment,
                                                style: t.bodyMedium?.copyWith(
                                                    color: c.onSurfaceVariant))
                                        ]))
                                  ]),
                                  if (widget.garment != 'Perahan Tunban')
                                    Padding(
                                        padding: const EdgeInsets.only(top: 12),
                                        child: TextField(
                                            controller: garment,
                                            readOnly: widget.lockGarment,
                                            decoration: InputDecoration(
                                                labelText:
                                                    tr(context, 'Garment')))),
                                  const SizedBox(height: 18),
                                  Row(children: [
                                    Expanded(
                                        child: Tr('Quick measurement card',
                                            style: t.titleMedium?.copyWith(
                                                fontWeight: FontWeight.bold))),
                                    Text(
                                        '$filled / ${quickMeasurements.length}',
                                        textDirection: TextDirection.ltr,
                                        style: t.labelLarge
                                            ?.copyWith(color: c.primary))
                                  ]),
                                  const SizedBox(height: 5),
                                  Tr('Fractions accepted: 12½ or 12 1/2',
                                      style: t.bodySmall),
                                  const SizedBox(height: 5),
                                  LinearProgressIndicator(
                                      value: filled / quickMeasurements.length,
                                      minHeight: 4,
                                      borderRadius: BorderRadius.circular(6)),
                                  const SizedBox(height: 6),
                                  quickGrid(),
                                  TextButton.icon(
                                      onPressed: () =>
                                          setState(() => advanced = !advanced),
                                      icon: Icon(advanced
                                          ? Icons.expand_less
                                          : Icons.expand_more),
                                      label: const Tr('Advanced measurements')),
                                  if (advanced) advancedGrid(),
                                  const SizedBox(height: 12),
                                  StylePreferences(
                                      lang: lang,
                                      values: preferences,
                                      initiallyExpanded: true,
                                      onChanged: (key, value) => setState(() {
                                            if (value.isEmpty) {
                                              preferences.remove(key);
                                            } else {
                                              preferences[key] = value;
                                            }
                                          })),
                                  if (inputs.keys.any((k) =>
                                      !tailorFields.any((f) => f[0] == k))) ...[
                                    const SizedBox(height: 16),
                                    const Tr(
                                        'Previous / custom measurements (preserved)'),
                                    for (final e in inputs.entries.where((e) =>
                                        !tailorFields
                                            .any((f) => f[0] == e.key)))
                                      Padding(
                                          padding:
                                              const EdgeInsets.only(top: 10),
                                          child: TextFormField(
                                              controller: e.value,
                                              validator: validate,
                                              keyboardType: TextInputType.text,
                                              textDirection: TextDirection.ltr,
                                              decoration: InputDecoration(
                                                  labelText: measurementLabel(
                                                      lang, e.key),
                                                  suffixText: tr(
                                                      context, widget.unit))))
                                  ],
                                  const SizedBox(height: 16),
                                  TextField(
                                      key: const ValueKey('measurement-notes'),
                                      controller: notes,
                                      maxLines: 3,
                                      decoration: InputDecoration(
                                          labelText: tr(context,
                                              'Notes / measurement method'))),
                                  const SizedBox(height: 16),
                                  const Tr(
                                      'Diagram is schematic. Confirm flat width versus circumference with your tailor before cutting fabric.')
                                ]))
                          ]);
                    })))));
  }
}

class GarmentPainter extends CustomPainter {
  final bool trousers;
  final int selected;
  final double progress;
  GarmentPainter(this.trousers, this.selected, [this.progress = 1]);
  @override
  void paint(Canvas canvas, Size size) {
    final scale = (size.width / 300).clamp(0.0, size.height / 290).toDouble();
    canvas.translate(
        (size.width - 300 * scale) / 2, (size.height - 290 * scale) / 2);
    canvas.scale(scale);
    final p = Path();
    final pts = trousers
        ? [
            [75, 38],
            [225, 38],
            [232, 90],
            [206, 264],
            [167, 264],
            [150, 139],
            [133, 264],
            [94, 264],
            [68, 90]
          ]
        : [
            [100, 42],
            [132, 28],
            [150, 48],
            [168, 28],
            [200, 42],
            [265, 132],
            [235, 150],
            [201, 96],
            [212, 264],
            [88, 264],
            [99, 96],
            [65, 150],
            [35, 132]
          ];
    p.moveTo(pts.first[0].toDouble(), pts.first[1].toDouble());
    for (final v in pts.skip(1)) {
      p.lineTo(v[0].toDouble(), v[1].toDouble());
    }
    p.close();
    canvas.drawShadow(p, const Color(0xff001827), 6, false);
    canvas.drawPath(
        p,
        Paint()
          ..shader = const LinearGradient(colors: [
            Color(0xffa4d3cc),
            Color(0xfff6fffe),
            Color(0xffd9eee9),
            Color(0xffffffff),
            Color(0xffb4dcd5)
          ], stops: [
            0,
            .32,
            .5,
            .68,
            1
          ]).createShader(p.getBounds()));
    canvas.drawPath(
        p,
        Paint()
          ..color = const Color(0xff172d3c)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
    final seam = Paint()
      ..color = const Color(0xff6f9e98)
      ..strokeWidth = 2;
    void stitch(double x, double y, double a, double b) =>
        canvas.drawLine(Offset(x, y), Offset(a, b), seam);
    if (trousers) {
      stitch(73, 54, 227, 54);
      stitch(93, 251, 135, 251);
      stitch(165, 251, 208, 251);
      stitch(150, 54, 150, 139);
    } else {
      stitch(132, 28, 129, 60);
      stitch(129, 60, 150, 48);
      stitch(168, 28, 171, 60);
      stitch(171, 60, 150, 48);
      stitch(150, 48, 150, 114);
      stitch(44, 120, 73, 138);
      stitch(256, 120, 227, 138);
      stitch(89, 253, 211, 253);
      canvas.drawRect(const Rect.fromLTWH(163, 86, 28, 32),
          seam..style = PaintingStyle.stroke);
    }
    canvas.save();
    canvas.clipPath(p);
    for (final x in [101.0, 119.0, 181.0, 199.0]) {
      final fold = Rect.fromLTWH(x - 8, 115, 16, 148);
      canvas.drawRect(
          fold,
          Paint()
            ..shader = const LinearGradient(colors: [
              Color(0x00003642),
              Color(0x18003642),
              Color(0x55ffffff),
              Color(0x00ffffff)
            ]).createShader(fold));
    }
    canvas.restore();
    if (!trousers) {
      for (double y = 61; y < 115; y += 16) {
        canvas.drawCircle(
            Offset(151, y + 1), 4, Paint()..color = const Color(0xff547f82));
        canvas.drawCircle(Offset(150, y), 3, Paint()..color = Colors.white);
      }
    }
    final g = guides[selected],
        a = Offset(g[0], g[1]),
        b = Offset.lerp(a, Offset(g[2], g[3]), progress)!;
    for (final outer in [true, false]) {
      final pen = Paint()
        ..color = outer ? const Color(0xff553711) : const Color(0xffffd328)
        ..strokeWidth = outer ? 10 : 6;
      canvas.drawLine(a, b, pen);
      for (final end in [a, b]) {
        canvas.drawCircle(end, outer ? 10 : 7, pen);
      }
    }
  }

  @override
  bool shouldRepaint(GarmentPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.selected != selected ||
      oldDelegate.trousers != trousers;
}
