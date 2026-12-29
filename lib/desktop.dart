part of 'main.dart';

// A new, unassigned job moves from whole to stitching when the cut is ready.
// Only single jobs may be changed. Keep other production workflows read-only.
Map<String, RowData> desktopJobs(List<RowData> items) {
  final result = <String, RowData>{};
  final seen = <String>{};
  for (final item in items) {
    final id = val(item, 'order_id');
    if (!seen.add(id)) {
      result.remove(id);
      continue;
    }
    final live = rows(item['jobs'] ?? [])
        .where((j) => j['state'] != 'cancelled')
        .toList();
    if (live.length == 1) result[id] = live.single;
  }
  return result;
}

String deskStage(RowData o, RowData? j) {
  final status = shopStatus(o);
  if (j == null || !['New', 'In progress'].contains(status)) return status;
  if (j['employee_id'] != null) return 'With worker';
  if (j['state'] == 'new')
    return j['stage'] == 'stitching' ? 'Awaiting worker' : 'New';
  return status;
}

bool workerLate(RowData o, RowData? j, String today) =>
    deskStage(o, j) == 'With worker' &&
    val(j!, 'due_date').isNotEmpty &&
    val(j, 'due_date').compareTo(today) < 0;

void desktopControls(
    RowData o, RowData? j, Map<String, String> actions, bool owner) {
  if (o['simple'] != true) return;
  final stage = deskStage(o, j);
  if (j == null) {
    actions.remove('assign');
    actions.remove('complete');
  }
  if (stage == 'New' && j != null && actions.containsKey('assign')) {
    actions['cut'] = 'Mark cutting complete';
  } else if (stage == 'With worker') {
    if (actions.containsKey('assign')) actions['assign'] = 'Change assignment';
    if (actions.containsKey('complete')) actions['complete'] = 'Record return';
  }
  if (o['status'] != 'Cancelled') {
    actions['sheet'] = 'Worker sheet';
    if (owner) actions['receipt'] = 'Customer receipt';
  }
}

extension _Desktop on _WorkspaceState {
  Future<void> deskAction(RowData order, String choice) async {
    final job = jobFor(order);
    if (choice == 'sheet' || choice == 'receipt') {
      if (choice == 'receipt' && !owner) return;
      try {
        final html = await orderPrintHtml(
            order: order,
            shopName: val(settings, 'name'),
            lang: LanguageScope.of(context),
            workerName: employeeName(order),
            deadline: job == null ? '' : val(job, 'due_date'),
            receipt: choice == 'receipt',
            customer: customerName(order),
            currency: val(settings, 'currency'),
            paid: received(order));
        await openPrintPreview(html);
      } catch (e) {
        if (mounted) showError(context, e);
      }
      return;
    }
    if (job == null) return;
    final patch = <String, dynamic>{
      if (job['state'] == 'new') 'stage': 'stitching'
    };
    if (choice == 'assign') {
      final answer = await stableDialog<RowData>(
          context,
          (_) => _Assignment(
              employees: employees.where((e) => e['active'] == true).toList(),
              job: job,
              order: order));
      if (answer == null || !mounted) return;
      patch.addAll(answer);
      if (job['state'] == 'new') patch['state'] = 'assigned';
    } else if (choice != 'cut' || deskStage(order, job) != 'New') {
      return;
    }
    await action(() async {
      // Compare the previous state and assignee, then change the job in one write.
      var query = this
          .api
          .from('jobs')
          .update(patch)
          .eq('shop_id', shop)
          .eq('id', job['id'])
          .eq('state', job['state'])
          .eq('stage', job['stage']);
      for (final k in ['employee_id', 'due_date']) {
        query = job[k] == null ? query.isFilter(k, null) : query.eq(k, job[k]);
      }
      final changed = await query.select('id').maybeSingle();
      if (changed == null && mounted)
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Tr('Order changed. Refresh and try again.')));
    });
  }

  Widget desktopBody() {
    final lang = LanguageScope.of(context);
    final colors = Theme.of(context).colorScheme;
    final today = dateNow();
    final home = tab == 0;
    final staffed = employees.any((e) => e['active'] == true) ||
        orders.any((o) => active(o) && o['employee_id'] != null);
    final list = orders.reversed.where((o) {
      final job = jobFor(o);
      if (home) return active(o);
      final text = [
        o['number'],
        customerName(o),
        employeeName(o),
        val(o, 'garment'),
        tr(context, val(o, 'garment')),
        find(customers, o['customer_id'])?['phone']
      ].join(' ');
      return normalizeOrderNumber(text).toLowerCase().contains(
              normalizeOrderNumber(search)
                  .replaceFirst('#', '')
                  .toLowerCase()) &&
          (orderFilter == 'Worker overdue'
              ? workerLate(o, job, today)
              : orderFilter == 'All' || deskStage(o, job) == orderFilter);
    }).toList();
    if (home) {
      list.sort((a, b) {
        final date = val(a, 'due_date').compareTo(val(b, 'due_date'));
        return date != 0
            ? date
            : money(a['number']).compareTo(money(b['number']));
      });
    }
    void select(String status) => filterDesk(status);
    Widget board() => ListView(
            key: ValueKey(tab),
            padding: const EdgeInsets.all(22),
            children: [
              Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Tr(home ? 'Work desk' : 'Orders',
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineMedium
                                  ?.copyWith(fontWeight: FontWeight.bold)),
                          Text(today,
                              style: TextStyle(color: colors.onSurfaceVariant))
                        ]),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      OutlinedButton.icon(
                          onPressed: () => customerForm(),
                          icon: const Icon(Icons.person_add_alt),
                          label: const Tr('New customer')),
                      if (owner)
                        FilledButton.icon(
                            onPressed: orderForm,
                            icon: const Icon(Icons.add),
                            label: const Tr('New order'))
                    ])
                  ]),
              const SizedBox(height: 20),
              if (home) ...[
                LayoutBuilder(builder: (_, box) {
                  final n = !staffed && box.maxWidth > 620
                      ? 3
                      : box.maxWidth > 940
                          ? 5
                          : box.maxWidth > 620
                              ? 3
                              : 2;
                  return Wrap(spacing: 10, runSpacing: 10, children: [
                    for (final item in [
                      ('New', Icons.receipt_long_outlined),
                      if (staffed) ...[
                        ('Awaiting worker', Icons.person_add_alt),
                        ('With worker', Icons.checkroom),
                        ('Worker overdue', Icons.schedule)
                      ] else
                        ('Awaiting collection', Icons.shopping_bag_outlined),
                      ('Completed', Icons.phone_in_talk_outlined)
                    ])
                      SizedBox(
                          width: (box.maxWidth - (n - 1) * 10) / n,
                          child: Material(
                              color: item.$1 == 'Worker overdue'
                                  ? colors.errorContainer
                                  : item.$1 == 'New'
                                      ? dotNavy
                                      : colors.primaryContainer,
                              borderRadius: BorderRadius.circular(18),
                              child: InkWell(
                                  borderRadius: BorderRadius.circular(18),
                                  onTap: () => select(item.$1),
                                  child: Padding(
                                      padding: const EdgeInsets.all(15),
                                      child: Builder(builder: (ctx) {
                                        final ink = item.$1 == 'New'
                                            ? Colors.white
                                            : item.$1 == 'Worker overdue'
                                                ? colors.onErrorContainer
                                                : colors.onPrimaryContainer;
                                        final count = list
                                            .where((o) =>
                                                item.$1 == 'Worker overdue'
                                                    ? workerLate(
                                                        o, jobFor(o), today)
                                                    : deskStage(o, jobFor(o)) ==
                                                        item.$1)
                                            .length;
                                        return Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              Row(children: [
                                                Icon(item.$2, color: ink),
                                                const Spacer(),
                                                Text('$count',
                                                    style: TextStyle(
                                                        fontSize: 26,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color: ink))
                                              ]),
                                              const SizedBox(height: 10),
                                              Tr(item.$1,
                                                  style: TextStyle(
                                                      color: ink,
                                                      fontWeight:
                                                          FontWeight.w600))
                                            ]);
                                      })))))
                  ]);
                }),
                const SizedBox(height: 20),
              ] else ...[
                searchBox('Search orders'),
                const SizedBox(height: 10),
                Wrap(spacing: 6, runSpacing: 4, children: [
                  for (final key in [
                    'All',
                    'New',
                    if (staffed) ...[
                      'Awaiting worker',
                      'With worker',
                      'Worker overdue'
                    ],
                    'Completed',
                    'Awaiting collection',
                    'Delivered',
                    'Cancelled'
                  ])
                    ChoiceChip(
                        label: Tr(key),
                        selected: orderFilter == key,
                        onSelected: (_) => select(key))
                ]),
                const SizedBox(height: 14)
              ],
              Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Tr(home ? 'Open orders' : 'Orders',
                        style: Theme.of(context).textTheme.titleLarge),
                    Wrap(spacing: 10, children: [
                      if (home)
                        TextButton(
                            onPressed: () => goTo(1),
                            child: const Tr('View all')),
                      if (home && list.isNotEmpty)
                        OutlinedButton.icon(
                            icon: const Icon(Icons.print_outlined),
                            label: const Tr('Daily work list'),
                            onPressed: () async {
                              try {
                                await openPrintPreview(workListHtml(
                                    lang,
                                    val(settings, 'name'),
                                    today,
                                    list,
                                    jobFor,
                                    employeeName));
                              } catch (e) {
                                if (mounted) showError(context, e);
                              }
                            })
                    ])
                  ]),
              const SizedBox(height: 10),
              if (list.isEmpty)
                emptyState(Icons.checkroom_outlined, 'No matching orders',
                    'Try another search or filter.')
              else
                Card(
                    clipBehavior: Clip.antiAlias,
                    child: LayoutBuilder(builder: (_, b) {
                      final wide = b.maxWidth >= 720;
                      Widget cell(String s,
                              {int flex = 2,
                              bool bold = false,
                              bool late = false}) =>
                          Expanded(
                              flex: flex,
                              child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 6),
                                  child: Text(s,
                                      style: TextStyle(
                                          fontWeight: bold
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                          color: late ? colors.error : null))));
                      return Column(children: [
                        Container(
                            color: colors.surfaceContainerHighest,
                            padding: const EdgeInsets.all(14),
                            child: Row(children: [
                              cell(tr(context, 'Order'), flex: 3, bold: true),
                              cell(tr(context, 'Status'), bold: true),
                              if (wide)
                                cell(tr(context, 'Employee'), bold: true),
                              cell(tr(context, 'Worker deadline'), bold: true),
                              cell(tr(context, 'Collection date'), bold: true),
                              const SizedBox(width: 25)
                            ])),
                        for (final o in list)
                          Builder(builder: (_) {
                            final job = jobFor(o);
                            final late = workerLate(o, job, today);
                            return InkWell(
                                onTap: () => orderDetail(o),
                                child: Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                        border: Border(
                                            bottom: BorderSide(
                                                color: colors.outlineVariant))),
                                    child: Row(children: [
                                      cell(
                                          '#${o["number"]}  ${customerName(o)}',
                                          flex: 3,
                                          bold: true),
                                      cell(tr(context, deskStage(o, job))),
                                      if (wide)
                                        cell(o['employee_id'] == null
                                            ? '—'
                                            : employeeName(o)),
                                      cell(
                                          job == null ||
                                                  job['employee_id'] == null
                                              ? '—'
                                              : val(job, 'due_date'),
                                          late: late,
                                          bold: late),
                                      cell(val(o, 'due_date'),
                                          late: overdue(o)),
                                      const Icon(Icons.arrow_forward_ios,
                                          size: 16)
                                    ])));
                          })
                      ]);
                    })),
            ]);
    return LayoutBuilder(builder: (_, box) {
      final extended = box.maxWidth >= 1050;
      return Row(children: [
        NavigationRail(
            extended: extended,
            backgroundColor: colors.surfaceContainerLow,
            selectedIndex: tab,
            onDestinationSelected: goTo,
            destinations: [
              for (final d in const [
                ('Home', Icons.dashboard_outlined),
                ('Orders', Icons.receipt_long_outlined),
                ('Customers', Icons.people_outline),
                ('Team', Icons.badge_outlined),
                ('Reports', Icons.bar_chart)
              ])
                NavigationRailDestination(
                    icon:
                        Tooltip(message: tr(context, d.$1), child: Icon(d.$2)),
                    label: Tr(d.$1))
            ]),
        const VerticalDivider(width: 1),
        Expanded(
            child: tab < 2
                ? board()
                : Column(children: [
                    if (tab == 2 || tab == 3 && owner)
                      Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: Padding(
                              padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
                              child: FilledButton.icon(
                                  onPressed: tab == 2
                                      ? () => customerForm()
                                      : () => employeeForm(),
                                  icon: const Icon(Icons.add),
                                  label: Tr(tab == 2
                                      ? 'New customer'
                                      : 'Add employee')))),
                    Expanded(
                        child: tab == 2
                            ? CustomerDirectory(
                                customers: customers,
                                orders: orders,
                                onOpen: customerDetail,
                                onOrder: owner ? startCustomerOrder : null)
                            : ListView(
                                key: ValueKey(tab),
                                padding: const EdgeInsets.all(24),
                                children: [content()]))
                  ]))
      ]);
    });
  }
}

class _Assignment extends StatefulWidget {
  final List<RowData> employees;
  final RowData job, order;
  const _Assignment(
      {required this.employees, required this.job, required this.order});
  @override
  State<_Assignment> createState() => _AssignmentState();
}

class _AssignmentState extends State<_Assignment> {
  late String? person =
      widget.employees.any((e) => e['id'] == widget.job['employee_id'])
          ? widget.job['employee_id']
          : null;
  late final now = DateUtils.dateOnly(DateTime.now());
  late final limit = DateTime.tryParse(val(widget.order, 'due_date'));
  late DateTime due = widget.job['employee_id'] != null
      ? DateTime.tryParse(val(widget.job, 'due_date')) ?? now
      : DateTime(now.year, now.month, now.day + 2);
  @override
  void initState() {
    super.initState();
    if (limit != null && due.isAfter(limit!)) due = limit!;
  }

  @override
  Widget build(BuildContext context) {
    final valid = !due.isBefore(now) && (limit == null || !due.isAfter(limit!));
    return AlertDialog(
        title: const Tr('Assign'),
        content: SingleChildScrollView(
            child: SizedBox(
                width: 360,
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownButtonFormField<String>(
                          initialValue: person,
                          isExpanded: true,
                          decoration: InputDecoration(
                              labelText: tr(context, 'Select employee')),
                          items: [
                            for (final e in widget.employees)
                              DropdownMenuItem(
                                  value: val(e, 'id'),
                                  child: Text(val(e, 'name')))
                          ],
                          onChanged: (v) => setState(() => person = v)),
                      const SizedBox(height: 16),
                      Text(
                          '${tr(context, "Collection date")}   ${val(widget.order, "due_date")}'),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                          icon: const Icon(Icons.event),
                          onPressed: () async {
                            final d = await showDatePicker(
                                context: context,
                                firstDate: now,
                                lastDate: DateTime(now.year + 10, 12, 31),
                                initialDate: due.isBefore(now) ? now : due);
                            if (mounted && d != null) setState(() => due = d);
                          },
                          label: Text(
                              '${tr(context, "Worker deadline")}   ${orderDate(due)}')),
                      if (!valid)
                        Tr('Select a deadline on or before collection.',
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.error)),
                    ]))),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Tr('Cancel')),
          FilledButton(
              onPressed: !valid || person == null
                  ? null
                  : () => Navigator.pop(context,
                      {'employee_id': person, 'due_date': orderDate(due)}),
              child: const Tr('Assign'))
        ]);
  }
}
