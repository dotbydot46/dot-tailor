part of 'main.dart';

int paymentCents(dynamic n) => (money(n) * 100).round();
String paidStamp(RowData p) =>
    DateTime.tryParse(val(p, 'paid_at'))?.toLocal().toIso8601String() ?? '';
String paymentMethod(RowData p) => switch (val(p, 'method').toLowerCase()) {
      'cash' => 'Cash',
      'transfer' => 'Transfer',
      _ => 'Other'
    };
const paymentFilters = [
  'Outstanding balance',
  'Unpaid',
  'Partially paid',
  'Paid in full'
];

class PaymentBook {
  final Map<dynamic, List<RowData>> entries = {};
  final Map<dynamic, int> totals = {}, outstanding = {};
  final Map<String, int> today = {};
  final List<RowData> orders;
  PaymentBook(this.orders, List<RowData> payments, String day) {
    for (final p in payments) {
      final id = p['order_id'], amount = paymentCents(p['amount']);
      (entries[id] ??= []).add(p);
      totals[id] = (totals[id] ?? 0) + amount;
      if (paidStamp(p).startsWith(day)) {
        final method = paymentMethod(p);
        today[method] = (today[method] ?? 0) + amount;
      }
    }
    for (final o in orders) {
      final id = o['customer_id'], left = due(o);
      if (left > 0) outstanding[id] = (outstanding[id] ?? 0) + left;
    }
  }
  int paid(RowData o) => totals[o['id']] ?? 0;
  int due(RowData o) => o['status'] == 'Cancelled'
      ? 0
      : (paymentCents(o['price']) - paid(o)).clamp(0, 1 << 60).toInt();
  String status(RowData o) {
    if (o['status'] == 'Cancelled') return 'Cancelled';
    if (paid(o) > paymentCents(o['price'])) return 'Credit';
    if (due(o) == 0) return paid(o) == 0 ? 'No charge' : 'Paid in full';
    return paid(o) > 0 ? 'Partially paid' : 'Unpaid';
  }

  bool matches(RowData o, String key) =>
      key == 'Outstanding balance' ? due(o) > 0 : status(o) == key;
}

extension _Payments on _WorkspaceState {
  Future<void> paymentHistory(dynamic customerId) async {
    if (!owner || !desk || busy) return;
    final account =
        orders.where((o) => o['customer_id'] == customerId).toList();
    final book = PaymentBook(account, payments, dateNow());
    account.sort((a, b) {
      final due = book.due(b).compareTo(book.due(a));
      return due == 0
          ? val(b, 'created_at').compareTo(val(a, 'created_at'))
          : due;
    });
    final selected = await stableDialog<RowData>(
        context,
        (ctx) => AlertDialog(
                title: Text(
                    "${tr(ctx, 'Payment history')} · ${find(customers, customerId)?['name'] ?? tr(ctx, 'Customer')}"),
                content: SizedBox(
                    width: 570,
                    height: 480,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text(
                          "${tr(ctx, 'Outstanding balance')}   ${fmt((book.outstanding[customerId] ?? 0) / 100)}",
                          style: Theme.of(ctx).textTheme.titleMedium),
                      if (account.isEmpty) const Tr('No orders yet'),
                      Expanded(
                          child: ListView.builder(
                              itemCount: account.length,
                              itemBuilder: (_, i) {
                                final o = account[i];
                                return Card(
                                    child: Padding(
                                        padding: const EdgeInsets.all(14),
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              Wrap(
                                                  alignment: WrapAlignment
                                                      .spaceBetween,
                                                  children: [
                                                    Text(
                                                        "#${o['number']} · ${fmt(o['price'])}",
                                                        style: Theme.of(ctx)
                                                            .textTheme
                                                            .titleMedium),
                                                    Tr(book.status(o))
                                                  ]),
                                              PaymentEntries(
                                                  book.entries[o['id']] ?? [],
                                                  val(settings, 'currency')),
                                              if (book.due(o) > 0)
                                                Wrap(
                                                    alignment: WrapAlignment
                                                        .spaceBetween,
                                                    crossAxisAlignment:
                                                        WrapCrossAlignment
                                                            .center,
                                                    children: [
                                                      Text(
                                                          "${tr(ctx, 'Balance')}  ${fmt(book.due(o) / 100)}"),
                                                      TextButton.icon(
                                                          onPressed: () =>
                                                              Navigator.pop(
                                                                  ctx, o),
                                                          icon: const Icon(
                                                              Icons.add_card),
                                                          label: const Tr(
                                                              'Record payment'))
                                                    ])
                                            ])));
                              }))
                    ])),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Tr('Close'))
                ]));
    if (selected != null && mounted) await collectPayment(selected);
  }

  Future<void> balances() async {
    if (!owner || !desk || busy) return;
    final book = PaymentBook(orders, payments, dateNow());
    final names = {for (final c in customers) c['id']: c};
    final sorted = book.outstanding.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    String query = '';
    final id = await stableDialog<String>(
        context,
        (ctx) => StatefulBuilder(builder: (_, update) {
              final filtered = sorted
                  .where((e) => matchesCustomer(names[e.key] ?? {}, query))
                  .toList();
              return AlertDialog(
                  title: const Tr('Outstanding balances'),
                  content: SizedBox(
                      width: 540,
                      height: 480,
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                                "${tr(ctx, 'All time')} · ${fmt(filtered.fold<int>(0, (sum, e) => sum + e.value) / 100)}",
                                style: Theme.of(ctx).textTheme.titleMedium),
                            const SizedBox(height: 12),
                            TextField(
                                decoration: InputDecoration(
                                    prefixIcon: const Icon(Icons.search),
                                    hintText: tr(ctx, 'Search customers')),
                                onChanged: (s) => update(() => query = s)),
                            if (filtered.isEmpty)
                              const Padding(
                                  padding: EdgeInsets.all(18),
                                  child: Tr('No records available')),
                            Expanded(
                                child: ListView.builder(
                                    itemCount: filtered.length,
                                    itemBuilder: (_, i) {
                                      final e = filtered[i],
                                          c = names[e.key] ?? {};
                                      return ListTile(
                                          contentPadding: EdgeInsets.zero,
                                          title: Text(val(c, 'name')),
                                          subtitle: Text(val(c, 'phone'),
                                              textDirection: TextDirection.ltr),
                                          trailing: Text(fmt(e.value / 100),
                                              style: Theme.of(ctx)
                                                  .textTheme
                                                  .titleSmall),
                                          onTap: () =>
                                              Navigator.pop(ctx, e.key));
                                    }))
                          ])),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Tr('Close'))
                  ]);
            }));
    if (id != null && mounted) await paymentHistory(id);
  }

  Future<void> collectPayment(RowData o) async {
    if (!owner || busy || o['status'] == 'Cancelled') return;
    final entries = payments.where((p) => p['order_id'] == o['id']).toList();
    final balance = paymentCents(o['price']) -
        entries.fold<int>(0, (s, p) => s + paymentCents(p['amount']));
    if (balance <= 0) return;
    final result = await stableDialog<RowData>(
        context,
        (_) => PaymentDialog(
            name: customerName(o),
            number: val(o, 'number'),
            currency: val(settings, 'currency'),
            balance: balance,
            entries: entries));
    if (result == null || !mounted || busy) return;
    final request = const Uuid().v4();
    final amount = (result['cents'] as int) / 100;
    final method = result['method'] as String;
    busy = true;
    rebuildDesk();
    try {
      if (local != null) {
        local!
            .payment(request, o['id'], amount, method, expectedCents: balance);
      } else {
        // Use the existing transactional balance check and permanent retry token.
        await _exchange(api, {
          's': shop,
          'actor_id': api.auth.currentUser!.id,
          'edits': [
            {
              'kind': 'pay',
              'target': o['id'],
              'id': request,
              'data': {
                'amount': amount,
                'balance': balance / 100,
                'method': method,
                'request': request
              }
            }
          ]
        });
      }
      if (!mounted) return;
      await refresh();
      if (mounted && error == null)
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content:
                Text("${tr(context, 'Payment recorded')} · ${fmt(amount)}")));
    } catch (_) {
      if (!mounted) return;
      await refresh();
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Tr(payments.any((p) => p['id'] == request)
                ? 'Payment recorded'
                : 'Check payment history before retrying.')));
    } finally {
      busy = false;
      rebuildDesk();
    }
  }
}

class PaymentEntries extends StatelessWidget {
  const PaymentEntries(this.entries, this.currency, {super.key});
  final List<RowData> entries;
  final String currency;
  @override
  Widget build(BuildContext context) {
    final list = entries.toList()
      ..sort((a, b) => paidStamp(b).compareTo(paidStamp(a)));
    return Column(children: [
      for (final p in list)
        Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(children: [
              Expanded(
                  child: Text(
                      [
                        if (paidStamp(p).isNotEmpty)
                          paidStamp(p).substring(0, 16).replaceFirst('T', ' '),
                        tr(context, paymentMethod(p))
                      ].join(' · '),
                      style: Theme.of(context).textTheme.bodySmall)),
              Text('$currency ${money(p['amount']).toStringAsFixed(2)}',
                  textDirection: TextDirection.ltr)
            ]))
    ]);
  }
}

class PaymentDialog extends StatefulWidget {
  const PaymentDialog(
      {super.key,
      required this.name,
      required this.number,
      required this.currency,
      required this.balance,
      required this.entries});
  final String name, number, currency;
  final int balance;
  final List<RowData> entries;
  @override
  State<PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<PaymentDialog> {
  final amount = TextEditingController();
  String method = 'Cash';
  bool checked = false, closing = false;
  @override
  void dispose() {
    amount.dispose();
    super.dispose();
  }

  String cash(int cents) =>
      '${widget.currency} ${(cents / 100).toStringAsFixed(2)}';
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), c = theme.colorScheme;
    final cents = paymentCents(parseOrderAmount(amount.text) ?? 0);
    final valid = cents > 0 && cents <= widget.balance;
    final duplicate = valid &&
        widget.entries.any((p) =>
            paymentCents(p['amount']) == cents &&
            paidStamp(p).startsWith(dateNow()));
    return AlertDialog(
        title: Text("${tr(context, 'Record payment')}  #${widget.number}"),
        content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                  Text(widget.name, style: theme.textTheme.titleMedium),
                  Text(
                      "${tr(context, 'Current balance')} · ${cash(widget.balance)}",
                      style: theme.textTheme.titleLarge
                          ?.copyWith(color: c.primary)),
                  PaymentEntries(widget.entries, widget.currency),
                  const SizedBox(height: 14),
                  TextField(
                      controller: amount,
                      autofocus: true,
                      textDirection: TextDirection.ltr,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() => checked = false),
                      decoration: InputDecoration(
                          labelText: tr(context, 'Amount'),
                          suffixText: widget.currency,
                          errorMaxLines: 3,
                          errorText: amount.text.isNotEmpty && !valid
                              ? tr(context,
                                  'Enter an amount above zero up to the balance.')
                              : null)),
                  Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton(
                          onPressed: () => setState(() {
                                amount.text =
                                    (widget.balance / 100).toStringAsFixed(2);
                                checked = false;
                              }),
                          child: const Tr('Full balance'))),
                  Wrap(spacing: 6, children: [
                    for (final key in ['Cash', 'Transfer', 'Other'])
                      ChoiceChip(
                          label: Tr(key),
                          selected: method == key,
                          onSelected: (_) => setState(() {
                                method = key;
                                checked = false;
                              }))
                  ]),
                  if (valid)
                    Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: Text(
                            "${tr(context, 'Balance after payment')} · ${cash(widget.balance - cents)}",
                            style: theme.textTheme.titleMedium)),
                  if (duplicate)
                    CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Tr(
                            'This amount was recorded today. Confirm this is another payment.',
                            style: TextStyle(color: c.error)),
                        value: checked,
                        onChanged: (v) => setState(() => checked = v == true))
                ]))),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Tr('Cancel')),
          FilledButton(
              onPressed: !valid || closing || (duplicate && !checked)
                  ? null
                  : () {
                      if (closing) return;
                      closing = true;
                      Navigator.pop(
                          context, {'cents': cents, 'method': method});
                    },
              child: Text(valid
                  ? "${tr(context, 'Confirm payment')} · ${cash(cents)}"
                  : tr(context, 'Confirm payment')))
        ]);
  }
}
