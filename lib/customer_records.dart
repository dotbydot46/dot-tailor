part of 'main.dart';

class CustomerRecords extends StatelessWidget {
  const CustomerRecords(
      {super.key,
      required this.customer,
      required this.records,
      required this.orders,
      this.canOrder = false,
      this.showPayments = false});
  final RowData customer;
  final List<RowData> records, orders;
  final bool canOrder, showPayments;

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, bounds) {
        final theme = Theme.of(context);
        final t = theme.textTheme;
        final c = theme.colorScheme;
        final name = val(customer, 'name').trim();
        final phone = val(customer, 'phone').trim();
        final notes = val(customer, 'notes').trim();
        final wide = bounds.maxWidth >= 960 && bounds.maxHeight >= 450;
        final active = orders
            .where((o) => !['Delivered', 'Cancelled'].contains(o['status']))
            .length;
        final paymentButton = IconButton(
            tooltip: tr(context, 'Payment history'),
            icon: const Icon(Icons.account_balance_wallet_outlined),
            onPressed: () => Navigator.pop(context, 'payments'));
        final edit = IconButton(
            tooltip: tr(context, 'Edit'),
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.pop(context, 'edit'));
        final add = FilledButton.icon(
            onPressed: () => Navigator.pop(context, 'measure'),
            icon: const Icon(Icons.add),
            label: const Tr('New measurements'));
        final order = FilledButton.icon(
            onPressed: () => Navigator.pop(context, 'order'),
            icon: const Icon(Icons.add),
            label: const Tr('New order'));
        final history = ListView.builder(
            primary: false,
            key: const PageStorageKey('records'),
            padding: EdgeInsets.all(wide ? 0 : 12),
            itemCount: records.length + 1,
            itemBuilder: (_, i) {
              if (i == 0)
                return Column(children: [
                  if (notes.isNotEmpty)
                    Container(
                        padding: const EdgeInsets.all(14),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                            color: c.secondaryContainer.withAlpha(90),
                            borderRadius: BorderRadius.circular(12)),
                        child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.sticky_note_2_outlined,
                                  size: 19, color: c.primary),
                              const SizedBox(width: 10),
                              Expanded(child: Text(notes))
                            ])),
                  if (records.isEmpty)
                    Padding(
                        padding: const EdgeInsets.only(top: 48),
                        child: Column(children: [
                          Icon(Icons.straighten_outlined,
                              color: c.primary, size: 36),
                          const SizedBox(height: 10),
                          const Tr('No measurements')
                        ]))
                ]);
              return MeasurementRecordCard(
                  key: ValueKey(records[i - 1]['id'] ?? i),
                  record: records[i - 1],
                  latest: i == 1,
                  version: records.length - i + 1);
            });
        final orderList = orders.isEmpty
            ? const Center(child: Tr('No orders yet'))
            : ListView.builder(
                primary: false,
                key: const PageStorageKey('customer-orders'),
                padding: EdgeInsets.all(wide ? 0 : 12),
                itemCount: orders.length,
                itemBuilder: (_, i) {
                  final o = orders[orders.length - 1 - i];
                  final status = shopStatus(o);
                  final due = val(o, 'due_date');
                  final closed = ['Delivered', 'Cancelled'].contains(status);
                  final late = !closed &&
                      o['status'] != 'Ready' &&
                      due.isNotEmpty &&
                      due.compareTo(dateNow()) < 0;
                  final color = status == 'Cancelled'
                      ? c.error
                      : closed
                          ? c.onSurfaceVariant
                          : o['status'] == 'Ready'
                              ? c.primary
                              : c.tertiary;
                  return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      elevation: 0,
                      color: c.surface,
                      shape: RoundedRectangleBorder(
                          side: BorderSide(color: c.outlineVariant),
                          borderRadius: BorderRadius.circular(14)),
                      child: Padding(
                          padding: const EdgeInsets.all(15),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Wrap(
                                    alignment: WrapAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: [
                                      Text('#${o["number"]}',
                                          textDirection: TextDirection.ltr,
                                          style: t.titleSmall),
                                      DecoratedBox(
                                          decoration: BoxDecoration(
                                              color: color.withAlpha(23),
                                              borderRadius:
                                                  BorderRadius.circular(8)),
                                          child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      vertical: 5,
                                                      horizontal: 9),
                                              child: Tr(status,
                                                  style: t.labelMedium
                                                      ?.copyWith(
                                                          color: color,
                                                          fontWeight: FontWeight
                                                              .w600))))
                                    ]),
                                const SizedBox(height: 9),
                                Text(
                                    '${tr(context, val(o, "garment"))}${o["quantity"] == null ? "" : "  × ${o["quantity"]}"}',
                                    style: t.titleSmall),
                                if (due.isNotEmpty) ...[
                                  const SizedBox(height: 9),
                                  Wrap(spacing: 7, runSpacing: 4, children: [
                                    Tr('Collection date',
                                        style: t.bodySmall?.copyWith(
                                            color: c.onSurfaceVariant)),
                                    Text(due,
                                        textDirection: TextDirection.ltr,
                                        style: t.labelMedium?.copyWith(
                                            color:
                                                late ? c.error : c.onSurface)),
                                    if (late)
                                      Tr('Overdue',
                                          style: t.labelMedium
                                              ?.copyWith(color: c.error))
                                  ])
                                ]
                              ])));
                });
        if (wide) {
          Widget pane(String label, int count, Widget list) =>
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Flexible(
                      child: Tr(label,
                          style: t.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold))),
                  const SizedBox(width: 10),
                  Text('$count',
                      style: t.titleMedium?.copyWith(color: c.primary))
                ]),
                const SizedBox(height: 12),
                Expanded(child: list)
              ]);
          return Scaffold(
              appBar: AppBar(title: const Tr('Customers'), actions: [
                const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: DotBrandLogo(
                        product: 'Tailor',
                        width: 124,
                        height: 34,
                        onDark: true))
              ]),
              body: SafeArea(
                  child: Center(
                      child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1540),
                          child: Padding(
                              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                              child: Column(children: [
                                Container(
                                    key: const ValueKey('profile-banner'),
                                    padding: const EdgeInsets.all(20),
                                    decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(18),
                                        border: Border.all(
                                            color: c.primary.withAlpha(40)),
                                        gradient: LinearGradient(
                                            begin: AlignmentDirectional
                                                .centerStart,
                                            end: AlignmentDirectional.centerEnd,
                                            colors: [
                                              Color.alphaBlend(
                                                  c.primary.withAlpha(28),
                                                  c.surface),
                                              c.surface
                                            ])),
                                    child: Row(children: [
                                      CircleAvatar(
                                          radius: 30,
                                          backgroundColor: c.primary,
                                          foregroundColor: c.onPrimary,
                                          child: Text(
                                              name.isEmpty
                                                  ? '?'
                                                  : name.characters.first
                                                      .toUpperCase(),
                                              style: TextStyle(
                                                  fontSize: 24,
                                                  color: c.onPrimary))),
                                      const SizedBox(width: 16),
                                      Expanded(
                                          child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                            Tooltip(
                                                message: name,
                                                child: Text(name,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: t.headlineSmall
                                                        ?.copyWith(
                                                            fontWeight:
                                                                FontWeight
                                                                    .w700))),
                                            const SizedBox(height: 6),
                                            Wrap(
                                                spacing: 14,
                                                runSpacing: 4,
                                                children: [
                                                  if (phone.isEmpty)
                                                    const Tr(
                                                        'No phone recorded')
                                                  else
                                                    SelectableText(phone,
                                                        textDirection:
                                                            TextDirection.ltr),
                                                  Text(
                                                      '$active  ${tr(context, "active jobs")}',
                                                      style: t.bodyMedium
                                                          ?.copyWith(
                                                              color: c.primary))
                                                ])
                                          ])),
                                      const SizedBox(width: 12),
                                      Flexible(
                                          child: Wrap(
                                              alignment: WrapAlignment.end,
                                              spacing: 10,
                                              runSpacing: 6,
                                              children: [
                                            edit,
                                            if (showPayments) paymentButton,
                                            OutlinedButton.icon(
                                                onPressed: () => Navigator.pop(
                                                    context, 'measure'),
                                                icon: const Icon(
                                                    Icons.straighten),
                                                label: const Tr(
                                                    'New measurements')),
                                            if (canOrder) order
                                          ]))
                                    ])),
                                const SizedBox(height: 22),
                                Expanded(
                                    child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                      Expanded(
                                          flex: 7,
                                          child: pane('Measurement history',
                                              records.length, history)),
                                      const SizedBox(width: 20),
                                      Expanded(
                                          flex: 3,
                                          child: pane('Order history',
                                              orders.length, orderList))
                                    ]))
                              ]))))));
        }
        return DefaultTabController(
            length: 2,
            child: Scaffold(
                appBar: AppBar(
                    title: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name,
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                          if (phone.isNotEmpty)
                            Text(phone,
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(
                                    fontSize: 14, color: Colors.white70))
                        ]),
                    actions: [if (showPayments) paymentButton, edit]),
                body: SafeArea(
                    child: Column(children: [
                  TabBar(tabs: [
                    Tab(
                        text:
                            "${tr(context, 'Measurements')}  ${records.length}"),
                    Tab(text: "${tr(context, 'Orders')}  ${orders.length}")
                  ]),
                  Expanded(child: TabBarView(children: [history, orderList]))
                ])),
                bottomNavigationBar: SafeArea(
                    top: false,
                    child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                        child: Row(children: [
                          Expanded(child: add),
                          if (canOrder) ...[
                            const SizedBox(width: 8),
                            IconButton.filledTonal(
                                tooltip: tr(context, 'New order'),
                                onPressed: () =>
                                    Navigator.pop(context, 'order'),
                                icon: const Icon(
                                    Icons.add_shopping_cart_outlined))
                          ]
                        ])))));
      });
}

class MeasurementRecordCard extends StatelessWidget {
  const MeasurementRecordCard(
      {super.key,
      required this.record,
      required this.latest,
      required this.version,
      this.expandOnOpen = false});
  final bool expandOnOpen;
  final RowData record;
  final bool latest;
  final int version;

  @override
  Widget build(BuildContext context) {
    final lang = LanguageScope.of(context);
    final index = styleLanguage(lang);
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final unit = val(record, 'unit');
    final stamp = DateTime.tryParse(val(record, 'created_at'))?.toLocal();
    final design = StyleNote.decode(val(record, 'notes'));
    final fields = styleFields
        .where((f) =>
            f.key != 'card_pattern' &&
            f.choices.containsKey(design.preferences[f.key]))
        .toList();
    final raw = record['values'];
    final values = raw is Map ? raw : const {};
    final keys = {
      for (final f in tailorFields)
        if (values.containsKey(f.first)) f.first,
      ...values.keys
    };
    String local(String en, String ps, String fa) => [en, ps, fa][index];
    Widget section(IconData icon, String title) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 10),
        child: Row(children: [
          Icon(icon, color: colors.primary, size: 19),
          const SizedBox(width: 8),
          Expanded(
              child: Text(title,
                  style:
                      text.titleSmall?.copyWith(fontWeight: FontWeight.bold)))
        ]));
    Widget grid(List<Widget> items, double min) =>
        LayoutBuilder(builder: (context, box) {
          final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
          final count =
              ((box.maxWidth + 8) / (min * scale + 8)).floor().clamp(1, 4);
          final w = (box.maxWidth - 8 * (count - 1)) / count;
          return Wrap(spacing: 8, runSpacing: 8, children: [
            for (final item in items) SizedBox(width: w, child: item)
          ]);
        });

    final sizes =
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      section(Icons.straighten_rounded,
          "${tr(context, 'Measurements')}  ·  ${tr(context, unit)}"),
      if (keys.isEmpty) const Tr('No measurements'),
      grid([
        for (final k in keys)
          Container(
              padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
              decoration: BoxDecoration(
                  color: colors.primary.withAlpha(18),
                  borderRadius: BorderRadius.circular(12)),
              child: Column(children: [
                Text(measurementLabel(lang, k.toString()),
                    textAlign: TextAlign.center, style: text.bodySmall),
                Text(productionMeasure(values[k], unit),
                    textDirection: TextDirection.ltr,
                    style: text.titleLarge?.copyWith(
                        color: colors.primary, fontWeight: FontWeight.w700))
              ]))
      ], lang == 'ps' && keys.length >= 7 ? 74 : 88),
    ]);
    final options =
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      section(
          Icons.checkroom_outlined,
          local(
              'Selected designs', 'ټاکل شوي ډیزاینونه', 'طرح‌های انتخاب شده')),
      if (fields.isEmpty)
        Text(
            local('No design options saved', 'ډیزاین نه دی ټاکل شوی',
                'طرح انتخاب نشده است'),
            style: text.bodyMedium),
      grid([
        for (final f in fields)
          Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.outlineVariant)),
              child: Row(children: [
                SizedBox(
                    width: 48,
                    height: 42,
                    child: CustomPaint(
                        painter: StyleSketch(f.key, design.preferences[f.key]!,
                            colors.primary))),
                const SizedBox(width: 6),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(f.labels[index],
                          style: text.labelSmall
                              ?.copyWith(color: colors.onSurfaceVariant)),
                      Text(f.choices[design.preferences[f.key]]![index],
                          style: text.titleSmall
                              ?.copyWith(fontWeight: FontWeight.bold))
                    ]))
              ]))
      ], 146),
    ]);
    return Card(
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 14),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
                color: latest
                    ? colors.primary.withAlpha(130)
                    : colors.outlineVariant)),
        child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
                key: PageStorageKey('measurement-${record['id'] ?? version}'),
                initiallyExpanded: latest || expandOnOpen,
                backgroundColor: colors.surface,
                collapsedBackgroundColor: colors.surface,
                tilePadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                leading: CircleAvatar(
                    backgroundColor: latest
                        ? colors.primary
                        : colors.surfaceContainerHighest,
                    child: Text('#$version',
                        textDirection: TextDirection.ltr,
                        style: text.labelLarge?.copyWith(
                            color:
                                latest ? colors.onPrimary : colors.onSurface))),
                title: Text(tr(context, val(record, 'garment')),
                    style: text.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold)),
                subtitle: Wrap(spacing: 8, children: [
                  if (latest)
                    Text(local('Latest', 'وروستۍ', 'جدیدترین'),
                        style: text.labelMedium?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.bold)),
                  if (stamp != null)
                    Text(stamp.toString().substring(0, 16),
                        textDirection: TextDirection.ltr, style: text.bodySmall)
                ]),
                childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                children: [
                  Container(height: 1, color: colors.outlineVariant),
                  LayoutBuilder(
                      builder: (_, b) => b.maxWidth >= 720
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                  Expanded(child: sizes),
                                  const SizedBox(width: 20),
                                  Expanded(child: options)
                                ])
                          : Column(children: [sizes, options])),
                  if (design.notes.trim().isNotEmpty) ...[
                    section(Icons.notes_rounded, tr(context, 'Instructions')),
                    Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(design.notes))
                  ]
                ])));
  }
}
