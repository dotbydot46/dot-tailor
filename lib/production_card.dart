part of 'main.dart';

class ProductionCard extends StatefulWidget {
  final RowData order;
  final RowData? job;
  final Future<void> Function(String)? printSaved;
  final Map<String, String> actions;
  final String? next, customer, employee, total, balance;
  final bool contactRecorded, canDuplicate;
  const ProductionCard(
      {super.key,
      this.job,
      this.printSaved,
      this.canDuplicate = false,
      required this.order,
      required this.actions,
      this.next,
      this.customer,
      this.employee,
      this.total,
      this.balance,
      this.contactRecorded = false});
  @override
  State<ProductionCard> createState() => _ProductionCardState();
}

class _SavedPrintBar extends StatefulWidget {
  final Future<void> Function(String) open;
  const _SavedPrintBar(this.open);
  @override
  State<_SavedPrintBar> createState() => _SavedPrintBarState();
}

class _SavedPrintBarState extends State<_SavedPrintBar> {
  bool busy = false;
  Future<void> printOne(String kind) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await widget.open(kind);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
      child: Material(
          elevation: 5,
          color: Theme.of(context).colorScheme.surface,
          child: Padding(
              padding: const EdgeInsets.all(14),
              child: Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.check_circle, color: Colors.teal),
                      SizedBox(width: 6),
                      Tr('Order saved')
                    ]),
                    FilledButton.icon(
                        onPressed: busy ? null : () => printOne('both'),
                        icon: const Icon(Icons.print_rounded),
                        label: const Tr('Print both')),
                    OutlinedButton.icon(
                        onPressed: busy ? null : () => printOne('receipt'),
                        icon: const Icon(Icons.receipt_long_outlined),
                        label: const Tr('Print receipt')),
                    OutlinedButton.icon(
                        onPressed: busy ? null : () => printOne('sheet'),
                        icon: const Icon(Icons.print_outlined),
                        label: const Tr('Print production card')),
                    TextButton(
                        onPressed:
                            busy ? null : () => Navigator.of(context).pop(),
                        child: const Tr('Done'))
                  ]))));
}

class _ProductionCardState extends State<ProductionCard> {
  int pieceIndex=0;
  final checked = <int>{};
  bool closing = false;
  static const inspection = [
    ['Measurements checked', 'اندازې وکتل شوې', 'اندازه‌ها بررسی شدند'],
    [
      'Collar matches selected design',
      'غاړه له ټاکلي ډیزاین سره سمه ده',
      'یخن مطابق طرح انتخابی است'
    ],
    [
      'Sleeves and cuffs checked',
      'لستوڼي او د هغو خولې وکتل شوې',
      'آستین و کف بررسی شدند'
    ],
    [
      'Pockets and placket checked',
      'جېبونه او پټۍ وکتل شول',
      'جیب‌ها و نوار پیش‌روی بررسی شدند'
    ],
    [
      'Stitching quality checked',
      'د ګنډلو کیفیت وکتل شو',
      'کیفیت دوخت بررسی شد'
    ],
    [
      'Garments finished and clean',
      'جامې بشپړې او پاکې دي',
      'لباس‌ها تکمیل و پاک هستند'
    ],
    ['Buttons checked', 'تڼۍ وکتل شوې', 'دکمه‌ها بررسی شدند'],
    ['Garments ironed', 'جامې اوتو شوې دي', 'لباس‌ها اتو شده‌اند'],
    [
      'Garments packed',
      'جامې په پاکټ کې بندې شوې دي',
      'لباس‌ها بسته‌بندی شده‌اند'
    ],
  ];
  int get language => styleLanguage(LanguageScope.of(context));
  String local(String en, String ps, String fa) => [en, ps, fa][language];
  bool get approving =>
      widget.actions.containsKey('next') && widget.next == 'Ready';
  void choose(String action) {
    if (closing ||
        (action == 'next' && approving && checked.length != inspection.length))
      return;
    closing = true;
    Navigator.pop(context, action);
  }

  String actionLabel(String key) => key == 'contact'
      ? local('Contact customer', 'له مشتري سره اړیکه ونیسئ',
          'با مشتری تماس بگیرید')
      : key == 'next' && widget.next == 'Quality check'
          ? local('Complete stitching', 'جوړه وګنډل شوه', 'دوخت لباس تکمیل شد')
          : key == 'next' && widget.next != 'Ready'
              ? '${tr(context, 'Move to')} ${tr(context, widget.next ?? '')}'
              : tr(context, widget.actions[key] ?? key);
  @override
  Widget build(BuildContext context) {
    final o = pieceAt(widget.order,pieceIndex), lang = LanguageScope.of(context);
    final raw = o['snapshot'];
    final snap = raw is Map ? raw : null;
    final stored = snap?['values'];
    final values =
        stored is Map ? Map<String, dynamic>.from(stored) : <String, dynamic>{};
    final unit = (snap?['unit'] ?? '').toString();
    final keys = <String>[
      for (final i in quickMeasurements)
        if (values.containsKey(tailorFields[i][0])) tailorFields[i][0],
      for (final k in values.keys)
        if (!quickMeasurements.any((i) => tailorFields[i][0] == k)) k
    ];
    final savedDesign = StyleNote.decode(val(o, 'notes'));
    final design = StyleNote(
        savedDesign.notes,
        Map<String, String>.of(savedDesign.preferences)
          ..remove('card_pattern'));
    final c = Theme.of(context).colorScheme;
    final desktop = widget.printSaved != null ||
        defaultTargetPlatform == TargetPlatform.windows &&
            widget.actions.containsKey('sheet');
    final primary = [
      'cut',
      if (desktop && o['employee_id'] == null) 'assign',
      'complete',
      'contact',
      'deliver',
      'next'
    ].where(widget.actions.containsKey).firstOrNull;

    final type = Theme.of(context).textTheme;
    final stage = desktop ? deskStage(o, widget.job) : shopStatus(o);
    final due = val(o, 'due_date');
    final workerDate =
        widget.job?['employee_id'] == null ? '' : val(widget.job!, 'due_date');
    final open = !['Ready', 'Delivered', 'Cancelled'].contains(o['status']);
    Widget fact(IconData icon, String label, String value,
            {bool late = false}) =>
        Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 18, color: late ? c.error : c.primary),
          const SizedBox(width: 8),
          Flexible(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Tr(label,
                    style:
                        type.labelMedium?.copyWith(color: c.onSurfaceVariant)),
                Text(value,
                    style: type.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: late ? c.error : c.onSurface)),
                if (late)
                  Tr('Overdue',
                      style: type.labelSmall?.copyWith(color: c.error))
              ]))
        ]);
    final facts = [
      if (val(o, 'colour').isNotEmpty)
        fact(Icons.palette_outlined, 'Fabric colour', val(o, 'colour')),
      if (widget.employee != null)
        fact(Icons.person_outline, 'Employee', widget.employee!),
      if (workerDate.isNotEmpty)
        fact(Icons.content_cut, 'Worker deadline', workerDate,
            late: open && workerDate.compareTo(dateNow()) < 0),
      if (due.isNotEmpty)
        fact(Icons.calendar_today_outlined, 'Collection date', due,
            late: !['Delivered', 'Cancelled'].contains(o['status']) &&
                due.compareTo(dateNow()) < 0),
      if (val(o, 'fabric').isNotEmpty)
        fact(Icons.layers_outlined, 'Fabric provider',
            tr(context, val(o, 'fabric'))),
      if (widget.total != null) ...[
        fact(Icons.receipt_long_outlined, 'Total price', widget.total!),
        fact(Icons.payments_outlined, 'Balance', widget.balance ?? '')
      ],
    ];
    Widget grid(List<Widget> cells, double min, int max) =>
        LayoutBuilder(builder: (ctx, box) {
          final n = ((box.maxWidth + 10) /
                  (min * MediaQuery.textScalerOf(ctx).scale(14) / 14 + 10))
              .floor()
              .clamp(1, max);
          final w = (box.maxWidth + 10) / n - 10;
          return Wrap(spacing: 10, runSpacing: 12, children: [
            for (final item in cells) SizedBox(width: w - .01, child: item)
          ]);
        });
    Widget section(IconData icon, String label, Widget content,
            {String? suffix}) =>
        Card(
            margin: EdgeInsets.zero,
            child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(children: [
                        Icon(icon, color: c.primary, size: 21),
                        const SizedBox(width: 9),
                        Expanded(
                            child: Text(label,
                                style: type.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700))),
                        if (suffix != null)
                          DecoratedBox(
                              decoration: BoxDecoration(
                                  color: c.secondaryContainer,
                                  borderRadius: BorderRadius.circular(8)),
                              child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 9, vertical: 4),
                                  child: Text(suffix,
                                      style: type.labelLarge?.copyWith(
                                          color: c.onSecondaryContainer))))
                      ]),
                      const SizedBox(height: 14),
                      content
                    ])));
    final measures = section(
        Icons.straighten_rounded,
        tr(context, 'Measurements'),
        values.isEmpty
            ? const Tr('No measurements')
            : grid([
                for (final k in keys)
                  Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 10),
                      decoration: BoxDecoration(
                          color: c.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: c.outlineVariant)),
                      child: Column(children: [
                        Text(measurementLabel(lang, k),
                            textAlign: TextAlign.center,
                            style: type.bodyMedium
                                ?.copyWith(color: c.onSurfaceVariant)),
                        const SizedBox(height: 4),
                        Text(productionMeasure(values[k], unit),
                            textDirection: TextDirection.ltr,
                            style: type.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800, color: c.primary))
                      ]))
              ], 100, 4),
        suffix: unit.isEmpty ? null : tr(context, unit));
    final selections = styleFields
        .where((f) => f.choices.containsKey(design.preferences[f.key]));
    final sketches = section(
        Icons.checkroom_outlined,
        local('Selected designs', 'ټاکل شوي ډیزاینونه', 'طرح‌های انتخاب شده'),
        selections.isEmpty
            ? Text(local('No design options saved', 'ډیزاین نه دی ټاکل شوی',
                'طرح انتخاب نشده است'))
            : grid([
                for (final f in selections)
                  Container(
                      key: ValueKey(
                          'style:${f.key}:${design.preferences[f.key]}'),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                          color: c.primaryContainer.withValues(alpha: .28),
                          borderRadius: BorderRadius.circular(12)),
                      child: Column(children: [
                        SizedBox(
                            width: 70,
                            height: 52,
                            child: CustomPaint(
                                painter: StyleSketch(f.key,
                                    design.preferences[f.key]!, c.primary))),
                        const SizedBox(height: 6),
                        Text(f.labels[language],
                            style: type.labelMedium
                                ?.copyWith(color: c.onSurfaceVariant),
                            textAlign: TextAlign.center),
                        Text(f.choices[design.preferences[f.key]]![language],
                            style: type.titleSmall
                                ?.copyWith(fontWeight: FontWeight.bold),
                            textAlign: TextAlign.center)
                      ]))
              ], 110, 3));
    return Scaffold(
        appBar: AppBar(
            title: Text(local('Production card', 'د ګنډلو کارت', 'کارت خیاطی')),
            actions: [
              if (widget.canDuplicate)
                if (MediaQuery.sizeOf(context).width >= 720)
                  FilledButton.tonalIcon(
                      onPressed: () => choose('duplicate'),
                      icon: const Icon(Icons.copy),
                      label: const Tr('Duplicate order'))
                else
                  IconButton(
                      tooltip: tr(context, 'Duplicate order'),
                      onPressed: () => choose('duplicate'),
                      icon: const Icon(Icons.copy)),
              if (widget.actions.containsKey('editOrder'))
                IconButton(
                    tooltip: tr(context, 'Edit order'),
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => choose('editOrder')),
              if (widget.actions.containsKey('history'))
                IconButton(
                    tooltip: tr(context, 'Change history'),
                    icon: const Icon(Icons.history),
                    onPressed: () => choose('history')),
              const LanguageMenu(),
              if (widget.actions.containsKey('cancelOrder'))
                PopupMenuButton<String>(
                    onSelected: choose,
                    itemBuilder: (_) => [
                          PopupMenuItem(
                              value: 'cancelOrder',
                              child: Tr('Cancel order',
                                  style: TextStyle(color: c.error)))
                        ])
            ]),
        body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1180),
                child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                    children: [
                      Card(
                          margin: EdgeInsets.zero,
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Container(
                                    decoration: const BoxDecoration(
                                        gradient: LinearGradient(
                                            begin:
                                                AlignmentDirectional.topStart,
                                            end: AlignmentDirectional.bottomEnd,
                                            colors: [
                                          Color(0xff132c3e),
                                          Color(0xff0a615e)
                                        ])),
                                    padding: const EdgeInsets.all(18),
                                    child: Row(children: [
                                      Expanded(
                                          child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                            Text('#${o['number']}',
                                                textDirection:
                                                    TextDirection.ltr,
                                                style: type.titleMedium
                                                    ?.copyWith(
                                                        color: const Color(
                                                            0xff91edda),
                                                        fontWeight:
                                                            FontWeight.w700)),
                                            if (widget.customer != null) ...[
                                              const SizedBox(height: 6),
                                              Text(widget.customer!,
                                                  style: type.headlineSmall
                                                      ?.copyWith(
                                                          color: Colors.white,
                                                          fontWeight:
                                                              FontWeight.bold))
                                            ],
                                            const SizedBox(height: 6),
                                            Row(children: [
                                              const Icon(
                                                  Icons.checkroom_rounded,
                                                  color: Colors.white70,
                                                  size: 19),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                  child: Text(
                                                      [
                                                        tr(context,
                                                            val(o, 'garment')),
                                                        if (o['quantity'] !=
                                                            null)
                                                          val(o, 'quantity')
                                                      ].join(' × '),
                                                      style: type.titleMedium
                                                          ?.copyWith(
                                                              color: Colors
                                                                  .white)))
                                            ])
                                          ])),
                                      const SizedBox(width: 14),
                                      Flexible(
                                          child: Align(
                                              alignment: AlignmentDirectional
                                                  .centerEnd,
                                              child: Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 16,
                                                      vertical: 12),
                                                  decoration: BoxDecoration(
                                                      color:
                                                          stage == 'With worker'
                                                              ? const Color(
                                                                  0xffffe9aa)
                                                              : const Color(
                                                                  0xffb9f5e0),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              14)),
                                                  child: Column(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Icon(
                                                            stage ==
                                                                    'With worker'
                                                                ? Icons
                                                                    .content_cut
                                                                : Icons
                                                                    .assignment_outlined,
                                                            color: const Color(
                                                                0xff163d38)),
                                                        const SizedBox(
                                                            height: 4),
                                                        Tr(stage,
                                                            textAlign: TextAlign
                                                                .center,
                                                            style: type
                                                                .titleMedium
                                                                ?.copyWith(
                                                                    color: const Color(
                                                                        0xff163d38),
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .bold))
                                                      ]))))
                                    ])),
                                if (widget.printSaved != null &&
                                    MediaQuery.sizeOf(context).width >= 850)
                                  _SavedPrintBar(widget.printSaved!),
                                if (facts.isNotEmpty)
                                  Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: grid(facts, 125, facts.length)),
                                if (widget.contactRecorded)
                                  const Padding(
                                      padding: EdgeInsets.all(12),
                                      child: Tr('Customer contact recorded')),
                              ])),
                      const SizedBox(height: 16),
                      if(pieceCount(widget.order)>1) PieceStrip(order:widget.order,selected:pieceIndex,onTap:(i)=>setState(()=>pieceIndex=i)),
                      if (design.notes.isNotEmpty) ...[
                        section(Icons.notes_rounded,
                            tr(context, 'Instructions'), Text(design.notes)),
                        const SizedBox(height: 16)
                      ],
                      LayoutBuilder(
                          builder: (_, box) => box.maxWidth >= 860
                              ? Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                      Expanded(flex: 6, child: measures),
                                      const SizedBox(width: 16),
                                      Expanded(flex: 5, child: sketches)
                                    ])
                              : Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                      measures,
                                      const SizedBox(height: 16),
                                      sketches
                                    ])),
                      const SizedBox(height: 12),
                      if (o['simple'] != true)
                        const Tr(
                            'Multiple production jobs: this pilot shows a summary only.')
                      else if (widget.next != null)
                        ProductionProgress(status: val(o, 'status')),
                      if (approving)
                        Card(
                            child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                          local('Quality inspection',
                                              'د کیفیت کتنه', 'بررسی کیفیت'),
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleLarge),
                                      Text(
                                          '${checked.length}/${inspection.length}'),
                                      const SizedBox(height: 8),
                                      LinearProgressIndicator(
                                          value: checked.length /
                                              inspection.length),
                                      const SizedBox(height: 8),
                                      Text(local(
                                          'Check each item before approval. Checks are not stored separately in this pilot.',
                                          'تر تایید مخکې هر توکی وګورئ. په دې ازمایښتي نسخه کې نښې جلا نه ثبتېږي.',
                                          'پیش از تأیید هر مورد را بررسی کنید. در این نسخه آزمایشی تیک‌ها جداگانه ذخیره نمی‌شوند.')),
                                      for (var i = 0;
                                          i < inspection.length;
                                          i++)
                                        CheckboxListTile(
                                            contentPadding: EdgeInsets.zero,
                                            value: checked.contains(i),
                                            title:
                                                Text(inspection[i][language]),
                                            onChanged: (v) => setState(() {
                                                  if (v == true) {
                                                    checked.add(i);
                                                  } else {
                                                    checked.remove(i);
                                                  }
                                                })),
                                    ]))),
                      if (!desktop)
                        for (final key in widget.actions.keys.where((k) =>
                            k != primary &&
                            !['editOrder', 'history', 'cancelOrder']
                                .contains(k)))
                          Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: OutlinedButton(
                                  onPressed: closing ? null : () => choose(key),
                                  child: Text(actionLabel(key)))),
                    ]))),
        bottomNavigationBar: widget.printSaved != null
            ? (MediaQuery.sizeOf(context).width >= 850
                ? null
                : _SavedPrintBar(widget.printSaved!))
            : desktop
                ? SafeArea(
                    child: Material(
                        color: c.surfaceContainerLow,
                        child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Wrap(
                                alignment: WrapAlignment.end,
                                spacing: 10,
                                runSpacing: 8,
                                children: [
                                  for (final k in widget.actions.keys.where(
                                      (k) =>
                                          k != primary &&
                                          ![
                                            'editOrder',
                                            'history',
                                            'cancelOrder'
                                          ].contains(k)))
                                    OutlinedButton.icon(
                                        icon: Icon(['both', 'sheet', 'receipt']
                                                .contains(k)
                                            ? Icons.print_outlined
                                            : Icons.arrow_forward_rounded),
                                        onPressed:
                                            closing ? null : () => choose(k),
                                        label: Text(actionLabel(k))),
                                  if (primary != null)
                                    FilledButton(
                                        onPressed: closing
                                            ? null
                                            : () => choose(primary),
                                        child: Text(actionLabel(primary))),
                                ]))))
                : primary == null
                    ? null
                    : SafeArea(
                        child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: FilledButton(
                                onPressed: closing ||
                                        (approving &&
                                            checked.length != inspection.length)
                                    ? null
                                    : () => choose(primary),
                                child: Text(actionLabel(primary))))));
  }
}
