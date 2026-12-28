part of 'main.dart';

class CustomerRecords extends StatelessWidget {
  const CustomerRecords(
      {super.key,
      required this.customer,
      required this.records,
      required this.orders});
  final RowData customer;
  final List<RowData> records, orders;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final phone = val(customer, 'phone').trim();
    final notes = val(customer, 'notes').trim();
    return DefaultTabController(
        length: 2,
        child: Scaffold(
            appBar: AppBar(
                title: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(val(customer, 'name'),
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                      if (phone.isNotEmpty)
                        Text(phone,
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(
                                fontSize: 14, color: Colors.white70))
                    ]),
                actions: [
                  IconButton(
                      tooltip: tr(context, 'Edit'),
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => Navigator.pop(context, 'edit'))
                ]),
            body: SafeArea(
                child: Center(
                    child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 720),
                        child: Column(children: [
                          TabBar(tabs: [
                            Tab(
                                text:
                                    "${tr(context, 'Measurements')}  ${records.length}"),
                            Tab(
                                text:
                                    "${tr(context, 'Orders')}  ${orders.length}")
                          ]),
                          Expanded(
                              child: TabBarView(children: [
                            ListView.builder(
                                key: const PageStorageKey('records'),
                                padding: const EdgeInsets.all(12),
                                itemCount: records.length + 1,
                                itemBuilder: (ctx, i) {
                                  if (i == 0)
                                    return Column(children: [
                                      if (notes.isNotEmpty)
                                        ListTile(
                                            leading: const Icon(
                                                Icons.sticky_note_2_outlined),
                                            title: Text(notes)),
                                      if (records.isEmpty)
                                        const Padding(
                                            padding: EdgeInsets.only(top: 60),
                                            child: Tr('No measurements')),
                                    ]);
                                  return MeasurementRecordCard(
                                      key: ValueKey(records[i - 1]['id'] ?? i),
                                      record: records[i - 1],
                                      latest: i == 1,
                                      version: records.length - i + 1);
                                }),
                            if (orders.isEmpty)
                              const Center(child: Tr('No orders yet'))
                            else
                              ListView.builder(
                                  padding: const EdgeInsets.all(12),
                                  itemCount: orders.length,
                                  itemBuilder: (_, i) {
                                    final o = orders[orders.length - 1 - i];
                                    return Card(
                                        child: ListTile(
                                            leading: Text("#${o['number']}",
                                                style: t.titleMedium),
                                            title: Tr(val(o, 'garment')),
                                            subtitle: Tr(val(o, 'status'))));
                                  })
                          ]))
                        ])))),
            bottomNavigationBar: SafeArea(
                top: false,
                child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: FilledButton.icon(
                        onPressed: () => Navigator.pop(context, 'measure'),
                        icon: const Icon(Icons.add),
                        label: const Tr('New measurements'))))));
  }
}

class MeasurementRecordCard extends StatelessWidget {
  const MeasurementRecordCard(
      {super.key,
      required this.record,
      required this.latest,
      required this.version});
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
    return Card(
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
                initiallyExpanded: latest,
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
                  section(Icons.straighten_rounded,
                      "${tr(context, 'Measurements')}  ·  ${tr(context, unit)}"),
                  if (keys.isEmpty) const Tr('No measurements'),
                  grid([
                    for (final k in keys)
                      Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 9, horizontal: 4),
                          decoration: BoxDecoration(
                              color: colors.primaryContainer.withAlpha(100),
                              borderRadius: BorderRadius.circular(12)),
                          child: Column(children: [
                            Text(measurementLabel(lang, k.toString()),
                                textAlign: TextAlign.center,
                                style: text.bodySmall),
                            Text(productionMeasure(values[k], unit),
                                textDirection: TextDirection.ltr,
                                style: text.titleLarge?.copyWith(
                                    color: colors.primary,
                                    fontWeight: FontWeight.w700))
                          ]))
                  ], lang == 'ps' && keys.length >= 7 ? 74 : 88),
                  section(
                      Icons.checkroom_outlined,
                      local('Selected designs', 'ټاکل شوي ډیزاینونه',
                          'طرح‌های انتخاب شده')),
                  if (fields.isEmpty)
                    Text(
                        local('No design options saved',
                            'ډیزاین نه دی ټاکل شوی', 'طرح انتخاب نشده است'),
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
                                width: 44,
                                height: 42,
                                child: CustomPaint(
                                    painter: StyleSketch(
                                        f.key,
                                        design.preferences[f.key]!,
                                        colors.primary))),
                            const SizedBox(width: 6),
                            Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                  Text(f.labels[index],
                                      style: text.labelSmall?.copyWith(
                                          color: colors.onSurfaceVariant)),
                                  Text(
                                      f.choices[design.preferences[f.key]]![
                                          index],
                                      style: text.titleSmall?.copyWith(
                                          fontWeight: FontWeight.bold))
                                ]))
                          ]))
                  ], 132),
                  if (design.notes.trim().isNotEmpty) ...[
                    section(Icons.notes_rounded, tr(context, 'Instructions')),
                    Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(design.notes))
                  ]
                ])));
  }
}
