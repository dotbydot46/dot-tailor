part of 'main.dart';

RowData correctionVersion(RowData o, RowData j, num paid) => {
      for (final k in [
        'status',
        'price',
        'quantity',
        'due_date',
        'employee_id',
        'snapshot',
        'notes',
        'garment',
        if (o.containsKey('pieces')) 'pieces',
        if (o.containsKey('colour')) 'colour',
      ])
        k: o[k],
      'worker_due': j['due_date'],
      'paid': (paid * 100).round() / 100
    };

extension _OrderCorrections on _WorkspaceState {
  Future<void> applyCorrection(RowData o, RowData patch) async {
    final j = jobFor(o);
    if (!owner || !desk || j == null || busy) return;
    final expected = correctionVersion(o, j, received(o));
    final id = o['id'];
    busy = true;
    rebuildDesk();

    try {
      if (local != null && !hybrid) {
        local!.correct(id, expected, patch);
      } else {
        if (hybrid && (local!.pending.isNotEmpty || local!.exchanging)) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Tr('Sync before editing this order.')));
          return;
        }
        await api.rpc('correct_order_083', params: {
          's': shop,
          'target': id,
          'expected': expected,
          'patch': patch
        });
      }

      if (!mounted) return;
      if (hybrid) {
        await syncDesk();
      } else {
        await refresh();
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Tr(
                e is PostgrestException && e.message.contains('Order changed')
                    ? 'Order changed. Refresh and try again.'
                    : 'Could not confirm changes. Refresh before retrying.')));
      return;
    } finally {
      busy = false;
      rebuildDesk();
    }
    if (!mounted) return;
    final saved = find(orders, id);
    if (saved == null || error != null || (hybrid && syncLabel != 'Synced')) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Tr('Saved. Refresh to see the changes.')));
      return;
    }
    if (patch['kind'] == 'edit') await orderDetail(saved);
  }

  Future<void> manageOrder(RowData o, String choice) async {
    if (!owner || !desk) return;
    if (choice == 'history') {
      try {
        final changes = local != null && !hybrid
            ? rows(o['corrections'] ?? [])
            : rows(await api.rpc('order_history_083',
                params: {'s': shop, 'target': o['id']}));
        if (mounted)
          await stableDialog<void>(
              context,
              (ctx) => AlertDialog(
                      title: const Tr('Change history'),
                      content: SizedBox(
                          width: 640,
                          child: SingleChildScrollView(
                              child:
                                  Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                if (changes.isEmpty)
                                  const Tr('No records available'),
                                for (final change in changes)
                                  historyEntry(change)
                              ]))),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Tr('Close'))
                      ]));
      } catch (e) {
        if (mounted) showError(context, e);
      }
      return;
    }
    final job = jobFor(o);
    if (job == null) return;
    final patch = await stableDialog<RowData>(
        context,
        (_) => CorrectionDialog(
            order: o,
            customer: customerName(o),
            job: job,
            paid: received(o),
            currency: val(settings, 'currency'),
            unit: val(settings, 'unit'),
            cancel: choice == 'cancelOrder'));
    if (patch != null && mounted) await applyCorrection(o, patch);
  }

  Widget historyEntry(RowData change) {
    final before = RowData.from(change['before']),
        after = RowData.from(change['after']);
    final date = DateTime.tryParse(val(change, 'at'))
            ?.toLocal()
            .toString()
            .substring(0, 16) ??
        '';
    final title = change['kind'] == 'cancel'
        ? 'Cancel order'
        : change['kind'] == 'reassign'
            ? 'Change assignment'
            : 'Edit order';
    String display(RowData v, String key) => switch (key) {
          'price' => fmt(v[key]),
          'employee_id' => tr(context, employeeName(v)),
          'status' => tr(context, val(v, key)),
          _ => val(v, key)
        };
    return Card(
        child: Padding(
            padding: const EdgeInsets.all(14),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${tr(context, title)} · $date',
                  style: Theme.of(context).textTheme.titleMedium),
              if (val(change, 'reason').isNotEmpty) Text(val(change, 'reason')),
              for (final f in const {
                'quantity': 'Quantity',
                'price': 'Total price',
                'due_date': 'Collection date',
                'employee_id': 'Employee',
                'worker_due': 'Worker deadline',
                'status': 'Status'
              }.entries)
                if (before[f.key] != after[f.key])
                  Text(
                      '${tr(context, f.value)}   ${display(before, f.key)} → ${display(after, f.key)}'),
              if (jsonEncode(before['snapshot']) !=
                      jsonEncode(after['snapshot']) ||
                  before['notes'] != after['notes'])
                for (final r in [before, after]) ...[
                  Tr(r == before ? 'Before change' : 'After change'),
                  MeasurementRecordCard(record: {
                    ...?r['snapshot'] as RowData?,
                    'garment': r['garment'],
                    'notes': r['notes'],
                    'id': "${change['at']}-${r == before}"
                  }, latest: false, version: r == before ? 1 : 2)
                ]
            ])));
  }
}

class CorrectionDialog extends StatefulWidget {
  const CorrectionDialog(
      {super.key,
      required this.order,
      required this.customer,
      required this.job,
      required this.paid,
      required this.currency,
      required this.unit,
      required this.cancel});
  final RowData order, job;
  final num paid;
  final String customer, currency, unit;
  final bool cancel;
  @override
  State<CorrectionDialog> createState() => _CorrectionDialogState();
}

class _CorrectionDialogState extends State<CorrectionDialog> {
  late final qty = TextEditingController(text: val(widget.order, 'quantity'));
  late final total = TextEditingController(
      text: money(widget.order['price']).toStringAsFixed(2));
  final reason = TextEditingController();
  late String due = val(widget.order, 'due_date');
  RowData? fit;
  String? problem;
  @override
  void dispose() {
    qty.dispose();
    total.dispose();
    reason.dispose();
    super.dispose();
  }

  Future<void> measure() async {
    final o = widget.order;
    final old = fit ?? o['snapshot'] as Map? ?? {};
    final unit = (old['unit'] ?? widget.unit).toString();
    final result = await Navigator.push<RowData>(
        context,
        MaterialPageRoute(
            builder: (_) => MeasurementStudio(
                lockGarment: true,
                customer: widget.customer,
                unit: unit,
                garment: val(o, 'garment'),
                notes: val(fit ?? o, 'notes'),
                old: old['values'] as Map? ?? {})));
    if (mounted && result != null)
      setState(() {
        fit = {...result, 'unit': unit};
        problem = null;
      });
  }

  void submit() {
    if (widget.cancel) {
      if (reason.text.trim().isEmpty) {
        setState(() => problem = 'Required');
        return;
      }
      Navigator.pop(context, {'kind': 'cancel', 'reason': reason.text.trim()});
      return;
    }
    final o = widget.order;
    final price = parseOrderAmount(total.text);
    var error = orderValidation(qty.text, total.text, '0');
    if (error == null && price! < double.parse(widget.paid.toStringAsFixed(2)))
      error = 'Price cannot be lower than payments received.';
    if (due != o['due_date'] &&
        widget.job['employee_id'] != null &&
        due.compareTo(val(widget.job, 'due_date')) < 0)
      error = 'Change the worker deadline first.';
    if ((fit ?? o['snapshot']) == null)
      error = 'Save measurements before continuing.';
    if (error != null) {
      setState(() => problem = error);
      return;
    }
    final quantity = parseOrderQuantity(qty.text);
    if (fit == null &&
        price == money(o['price']) &&
        quantity == o['quantity'] &&
        due == o['due_date']) {
      Navigator.pop(context);
      return;
    }
    Navigator.pop(context, {
      'kind': 'edit',
      'quantity': quantity,
      'price': price,
      'due_date': due,
      if (fit != null) 'fit': fit
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final o = widget.order;
    return AlertDialog(
        title: Text(
            "${tr(context, widget.cancel ? 'Cancel order' : 'Edit order')}  #${o['number']}"),
        content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                  Text(widget.customer,
                      style: Theme.of(context).textTheme.titleMedium),
                  Text(
                      "${tr(context, 'Paid')}   ${widget.currency} ${widget.paid.toStringAsFixed(2)}"),
                  const SizedBox(height: 18),
                  if (widget.cancel) ...[
                    const Tr(
                        'This stops the job. Recorded payments stay on file. No refund is issued.'),
                    const SizedBox(height: 14),
                    TextField(
                        controller: reason,
                        maxLines: 3,
                        maxLength: 500,
                        decoration: InputDecoration(
                            labelText: tr(context, 'Cancellation reason')))
                  ] else ...[
                    Row(children: [
                      Expanded(
                          child: TextField(
                              controller: qty,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                  labelText: tr(context, 'Quantity')))),
                      const SizedBox(width: 12),
                      Expanded(
                          flex: 2,
                          child: TextField(
                              controller: total,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration: InputDecoration(
                                  labelText: tr(context, 'Total price'),
                                  suffixText: widget.currency)))
                    ]),
                    ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.event_outlined),
                        title: const Tr('Collection date'),
                        subtitle: Text(due),
                        trailing: const Icon(Icons.edit_calendar_outlined),
                        onTap: () async {
                          final current =
                              DateTime.tryParse(due) ?? DateTime.now();
                          final day = await showDatePicker(
                              context: context,
                              initialDate: current,
                              firstDate: DateTime(current.year - 10),
                              lastDate: DateTime(current.year + 10));
                          if (mounted && day != null)
                            setState(() => due = orderDate(day));
                        }),
                    OutlinedButton.icon(
                        onPressed: measure,
                        icon: const Icon(Icons.straighten),
                        label: const Tr('Change measurements or design')),
                    if (fit != null) ...[
                      const Tr('Save the order to keep this new version.'),
                      MeasurementRecordCard(
                          record: fit!,
                          latest: false,
                          version: 1,
                          expandOnOpen: true)
                    ]
                  ],
                  if (problem != null)
                    Tr(problem!, style: TextStyle(color: c.error))
                ]))),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Tr('Close')),
          FilledButton(
              onPressed: submit,
              style: widget.cancel
                  ? FilledButton.styleFrom(
                      backgroundColor: c.error, foregroundColor: c.onError)
                  : null,
              child: Tr(widget.cancel ? 'Cancel order' : 'Save'))
        ]);
  }
}
