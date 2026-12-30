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
  if (owner && (o['simple'] == true || o['status'] == 'Cancelled')) {
    actions['history'] = 'Change history';
    if (o['simple'] == true &&
        j != null &&
        ['New', 'In progress'].contains(shopStatus(o))) {
      actions['editOrder'] = 'Edit order';
      actions['cancelOrder'] = 'Cancel order';
    }
  }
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
    if (owner) actions['both'] = 'Print both';
    actions['sheet'] = 'Worker sheet';
    if (owner) actions['receipt'] = 'Customer receipt';
  }
}

extension _Desktop on _WorkspaceState {
  Future<void> deskAction(RowData order, String choice) async {
    final job = jobFor(order);
    if (['both', 'sheet', 'receipt'].contains(choice)) {
      if (choice != 'sheet' && !owner) return;
      try {
        final html = await orderPrintHtml(
            order: order,
            shopName: val(settings, 'name'),
            lang: LanguageScope.of(context),
            workerName: employeeName(order),
            deadline: job == null ? '' : val(job, 'due_date'),
            receipt: choice == 'receipt',
            both: choice == 'both',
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
      if (owner && job['employee_id'] != null) {
        await applyCorrection(order, {
          'kind': 'reassign',
          'employee_id': answer['employee_id'],
          'worker_due': answer['due_date']
        });
        return;
      }
      patch.addAll(answer);
      if (job['state'] == 'new') patch['state'] = 'assigned';
    } else if (choice != 'cut' || deskStage(order, job) != 'New') {
      return;
    }
    await action(() async {
      if (local != null) {
        local!.change(order['id'], choice, patch);
        return;
      }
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
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final canvas = dark ? const Color(0xff101a23) : const Color(0xfff5f7fa);
    final surface = dark ? const Color(0xff17232e) : Colors.white;
    final border = dark ? const Color(0xff2c3c49) : const Color(0xffe0e6eb);
    final muted = colors.onSurfaceVariant;
    Color accent(String status) => switch (status) {
          'New' => dark ? const Color(0xff94baf5) : const Color(0xff315da7),
          'Awaiting worker' =>
            dark ? const Color(0xffefc27d) : const Color(0xff94600c),
          'With worker' =>
            dark ? const Color(0xffc1abff) : const Color(0xff7651b5),
          'Worker overdue' || 'Cancelled' => colors.error,
          'Completed' ||
          'Awaiting collection' ||
          'Delivered' =>
            dark ? const Color(0xff79dfae) : const Color(0xff15734c),
          _ => colors.primary,
        };
    final actionStyle = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(0, 42)),
      padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
      shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(9))),
    );
    final today = dateNow();
    final home = tab == 0;
    final book = owner && !home ? PaymentBook(orders, payments, today) : null;
    final staffed = employees.any((e) => e['active'] == true) ||
        orders.any((o) => active(o) && o['employee_id'] != null);
    final customerIndex = {for (final c in customers) c['id']: c};
    final employeeIndex = {for (final e in employees) e['id']: e};
    final query = normalizeOrderNumber(search).toLowerCase();
    final list = orders.reversed.where((o) {
      final job = jobFor(o);
      if (home) return active(o);
      if (query.startsWith('#')) {
        final prefix = query.substring(1).trim();
        final number = normalizeOrderNumber(val(o, 'number')).toLowerCase();
        final temporary = "l-${val(o, 'id').split('-').first.toLowerCase()}";
        if (!number.startsWith(prefix) &&
            !(hybrid && temporary.startsWith(prefix))) return false;
      }
      final customer = customerIndex[o['customer_id']];
      if (query.isNotEmpty &&
          !query.startsWith('#') &&
          !matchesPhone(customer?['phone']?.toString() ?? '', query)) {
        final text = [
          o['number'],
          if (hybrid) 'L-${val(o, 'id').split('-').first.toUpperCase()}',
          customer?['name'] ?? '',
          employeeIndex[o['employee_id']]?['name'] ?? '',
          val(o, 'garment'),
          val(o, 'colour'),
          tr(context, val(o, 'garment')),
          customer?['phone'] ?? ''
        ].join(' ');
        if (!normalizeOrderNumber(text).toLowerCase().contains(query))
          return false;
      }
      return (book != null && paymentFilters.contains(orderFilter)
          ? book.matches(o, orderFilter)
          : ['Due today', 'Overdue'].contains(orderFilter)
              ? matchesWork(o, orderFilter, today)
              : orderFilter == 'Worker overdue'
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
    Widget heading() {
      final stamp = lastLoaded?.toIso8601String();
      final ink = home
          ? (dark ? const Color(0xffd6fff5) : const Color(0xff123e3b))
          : colors.onSurface;
      final name = val(widget.member, 'name').trim();
      final personal = name.isNotEmpty &&
          !['owner', 'manager', 'employee'].contains(name.toLowerCase());
      final title = home
          ? (personal
              ? '${tr(context, "Hello")}, $name'
              : tr(context, 'Work desk'))
          : tr(context, 'Orders');
      final buttons = Wrap(spacing: 10, runSpacing: 8, children: [
        if (owner)
          FilledButton.icon(
              style: actionStyle.copyWith(
                  backgroundColor: WidgetStatePropertyAll(
                      dark ? const Color(0xff71dec7) : const Color(0xff00776a)),
                  foregroundColor: WidgetStatePropertyAll(
                      dark ? const Color(0xff07332d) : Colors.white)),
              onPressed: orderForm,
              icon: const Icon(Icons.add_rounded, size: 20),
              label: const Tr('New order')),
        OutlinedButton.icon(
            style: actionStyle.copyWith(
                backgroundColor: WidgetStatePropertyAll(surface.withAlpha(202)),
                side: WidgetStatePropertyAll(
                    BorderSide(color: colors.primary.withAlpha(64)))),
            onPressed: () => customerForm(),
            icon: const Icon(Icons.person_add_alt, size: 18),
            label: const Tr('New customer'))
      ]);
      final text =
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.headlineSmall
                ?.copyWith(color: ink, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Wrap(spacing: 12, runSpacing: 4, children: [
          Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.calendar_today_outlined, size: 14, color: ink),
            const SizedBox(width: 6),
            Text(today,
                textDirection: TextDirection.ltr,
                style: theme.textTheme.bodySmall?.copyWith(color: ink))
          ]),
          if (stamp != null)
            Text(
                '${tr(context, "Last refreshed")}  ${stamp.startsWith(today) ? "" : stamp.substring(0, 10)} ${stamp.substring(11, 16)}',
                style: theme.textTheme.bodySmall?.copyWith(color: ink))
        ]),
        if (home) ...[const SizedBox(height: 16), buttons]
      ]);
      if (!home)
        return Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [text, buttons]);
      return Container(
          key: const ValueKey('desk-welcome'),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                  color:
                      dark ? const Color(0xff275257) : const Color(0xffcfe8e1)),
              gradient: LinearGradient(
                  begin: AlignmentDirectional.centerStart,
                  end: AlignmentDirectional.centerEnd,
                  colors: dark
                      ? const [Color(0xff19333f), Color(0xff164747)]
                      : const [Color(0xffeffaf6), Color(0xffceeee6)])),
          child: LayoutBuilder(
              builder: (_, b) => Row(children: [
                    Expanded(
                        child: Padding(
                            padding: EdgeInsets.all(b.maxWidth < 500 ? 16 : 22),
                            child: text)),
                    if (b.maxWidth >= 620)
                      Padding(
                          padding: const EdgeInsetsDirectional.only(end: 16),
                          child: RepaintBoundary(
                              child: CustomPaint(
                                  size:
                                      Size(b.maxWidth >= 850 ? 282 : 212, 148),
                                  painter: const _SewingStillLife())))
                  ])));
    }

    void select(String status) => filterDesk(status);
    Widget board() => ListView(
            key: ValueKey(tab),
            padding: const EdgeInsets.all(24),
            children: [
              heading(),
              const SizedBox(height: 20),
              if (home) ...[
                if (owner && backup?.exportDue(DateTime.now()) == true)
                  Card(
                      child: ListTile(
                    leading: Icon(Icons.shield_outlined, color: colors.primary),
                    title: const Tr('Save a backup copy'),
                    subtitle:
                        const Tr('Keep a weekly copy on a separate drive.'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () async {
                      final restored = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                              builder: (_) => BackupPage(backup!)));
                      if (!mounted) return;
                      if (restored == true) {
                        widget.onSwitch();
                      } else {
                        rebuildDesk();
                      }
                    },
                  )),
                Wrap(spacing: 10, runSpacing: 6, children: [
                  for (final key in [
                    'Due today',
                    'Overdue',
                    if (staffed) 'Awaiting collection'
                  ])
                    ActionChip(
                      avatar: Icon(
                          switch (key) {
                            'Due today' => Icons.today_outlined,
                            'Overdue' => Icons.schedule_outlined,
                            _ => Icons.shopping_bag_outlined,
                          },
                          size: 17,
                          color: key == 'Overdue' && list.any(overdue)
                              ? colors.error
                              : colors.primary),
                      label: Text(
                          '${tr(context, key)}  ${list.where((o) => matchesWork(o, key, today)).length}'),
                      onPressed: () => select(key),
                    ),
                ]),
                const SizedBox(height: 14),
                LayoutBuilder(builder: (_, box) {
                  final items = [
                    ('New', Icons.receipt_long_outlined),
                    if (staffed) ...[
                      ('Awaiting worker', Icons.person_add_alt),
                      ('With worker', Icons.checkroom_outlined),
                      ('Worker overdue', Icons.schedule_outlined),
                    ] else
                      ('Awaiting collection', Icons.shopping_bag_outlined),
                    ('Completed', Icons.phone_in_talk_outlined),
                  ];
                  const gap = 12.0;
                  final n = !staffed && box.maxWidth >= 570
                      ? 3
                      : box.maxWidth >= 824
                          ? 5
                          : box.maxWidth >= 570
                              ? staffed && box.maxWidth >= 720
                                  ? 5
                                  : 3
                              : box.maxWidth >= 340
                                  ? 2
                                  : 1;
                  final width = (box.maxWidth - (n - 1) * gap) / n;
                  return Wrap(spacing: gap, runSpacing: gap, children: [
                    for (final item in items)
                      SizedBox(
                        width: width,
                        child: Builder(builder: (_) {
                          final count = list
                              .where((o) => item.$1 == 'Worker overdue'
                                  ? workerLate(o, jobFor(o), today)
                                  : deskStage(o, jobFor(o)) == item.$1)
                              .length;
                          final tone = item.$1 == 'Worker overdue' && count == 0
                              ? muted
                              : accent(item.$1);
                          final shape = RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(color: border),
                          );
                          return _LiftCard(
                              tone: tone,
                              child: Material(
                                color: surface,
                                shape: shape,
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  mouseCursor: SystemMouseCursors.click,
                                  hoverColor: tone.withAlpha(15),
                                  onTap: () => select(item.$1),
                                  child: Padding(
                                    padding: const EdgeInsets.all(13),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Row(children: [
                                          Container(
                                            width: 36,
                                            height: 36,
                                            decoration: BoxDecoration(
                                              color: tone
                                                  .withAlpha(dark ? 30 : 18),
                                              borderRadius:
                                                  BorderRadius.circular(9),
                                            ),
                                            child: Icon(item.$2,
                                                color: tone, size: 20),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                              child: Text(
                                            '$count',
                                            textAlign: TextAlign.end,
                                            style: theme
                                                .textTheme.headlineMedium
                                                ?.copyWith(
                                              height: 1.1,
                                              color:
                                                  item.$1 == 'Worker overdue' &&
                                                          count > 0
                                                      ? tone
                                                      : colors.onSurface,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          )),
                                        ]),
                                        const SizedBox(height: 8),
                                        ConstrainedBox(
                                          constraints: const BoxConstraints(
                                              minHeight: 36),
                                          child: Tr(item.$1,
                                              style: theme.textTheme.bodyMedium
                                                  ?.copyWith(
                                                      color: muted,
                                                      fontWeight:
                                                          FontWeight.w600)),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ));
                        }),
                      ),
                  ]);
                }),
                const SizedBox(height: 20),
              ] else ...[
                searchBox('Search orders'),
                const SizedBox(height: 10),
                Wrap(spacing: 6, runSpacing: 4, children: [
                  for (final key in [
                    'All',
                    'Due today',
                    'Overdue',
                    'New',
                    if (staffed) ...[
                      'Awaiting worker',
                      'With worker',
                      'Worker overdue'
                    ],
                    'Completed',
                    'Awaiting collection',
                    'Delivered',
                    'Cancelled',
                    if (owner) ...paymentFilters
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
                            style: actionStyle,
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
                    margin: EdgeInsets.zero,
                    elevation: 0,
                    color: surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: LayoutBuilder(builder: (_, b) {
                      final wide = b.maxWidth >= 720;
                      Widget cell(String s,
                              {int flex = 2,
                              bool bold = false,
                              bool late = false,
                              bool header = false,
                              bool date = false,
                              bool centered = false}) =>
                          Expanded(
                              flex: flex,
                              child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 6),
                                  child: Text(s,
                                      textDirection:
                                          date ? TextDirection.ltr : null,
                                      textAlign: date || centered
                                          ? TextAlign.center
                                          : TextAlign.start,
                                      style: (header
                                              ? theme.textTheme.labelLarge
                                              : theme.textTheme.bodyMedium)
                                          ?.copyWith(
                                              fontWeight: bold
                                                  ? FontWeight.w600
                                                  : FontWeight.normal,
                                              color: late
                                                  ? colors.error
                                                  : header
                                                      ? muted
                                                      : colors.onSurface))));
                      Widget statusCell(String status) {
                        final tone = accent(status);
                        return Expanded(
                            flex: 2,
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 6),
                              child: Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: tone.withAlpha(dark ? 30 : 17),
                                    borderRadius: BorderRadius.circular(7),
                                  ),
                                  child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                            width: 6,
                                            height: 6,
                                            decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: tone)),
                                        const SizedBox(width: 6),
                                        Flexible(
                                            child: Tr(status,
                                                style: theme
                                                    .textTheme.labelMedium
                                                    ?.copyWith(
                                                        color: tone,
                                                        fontWeight:
                                                            FontWeight.w600)))
                                      ]),
                                ),
                              ),
                            ));
                      }

                      final showPrice = owner && !home;
                      if (b.maxWidth < (showPrice ? 670 : 580)) {
                        return Column(children: [
                          for (final o in list)
                            InkWell(
                                onTap: () => orderDetail(o),
                                child: Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                        border: Border(
                                            bottom: BorderSide(color: border))),
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(children: [
                                            Expanded(
                                                flex: 3,
                                                child: Text(
                                                    [
                                                      '#${o["number"]}  ${customerName(o)}',
                                                      if (val(o, 'colour')
                                                          .isNotEmpty)
                                                        val(o, 'colour')
                                                    ].join(' · '),
                                                    style: theme
                                                        .textTheme.titleSmall)),
                                            statusCell(deskStage(o, jobFor(o)))
                                          ]),
                                          const SizedBox(height: 10),
                                          if (showPrice)
                                            Text(
                                                '${tr(context, 'Total price')}  ${fmt(o['price'])}',
                                                style: theme
                                                    .textTheme.titleSmall
                                                    ?.copyWith(
                                                        color: colors.primary)),
                                          if (book != null &&
                                              o['status'] != 'Cancelled')
                                            Text(
                                                '${tr(context, book.status(o))} · ${tr(context, 'Balance')} ${fmt(book.due(o) / 100)}'),
                                          if (o['employee_id'] != null)
                                            Text(
                                                '${employeeName(o)}  ·  ${tr(context, "Worker deadline")}  ${val(jobFor(o) ?? {}, "due_date")}',
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                        color: workerLate(
                                                                o,
                                                                jobFor(o),
                                                                today)
                                                            ? colors.error
                                                            : muted)),
                                          Text(
                                              '${tr(context, "Collection date")}  ${val(o, "due_date")}',
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                      color: overdue(o)
                                                          ? colors.error
                                                          : muted)),
                                        ])))
                        ]);
                      }
                      return Column(children: [
                        Container(
                            color: dark
                                ? const Color(0xff1c2a35)
                                : const Color(0xfff7f9fb),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 13),
                            child: Row(children: [
                              cell(tr(context, 'Order'),
                                  flex: 3, bold: true, header: true),
                              if (showPrice)
                                cell(tr(context, 'Total price'),
                                    bold: true, header: true),
                              cell(tr(context, 'Status'),
                                  bold: true, header: true),
                              if (wide)
                                cell(tr(context, 'Employee'),
                                    bold: true, header: true),
                              cell(tr(context, 'Worker deadline'),
                                  bold: true, header: true, centered: true),
                              cell(tr(context, 'Collection date'),
                                  bold: true, header: true, centered: true),
                              const SizedBox(width: 25)
                            ])),
                        for (final o in list)
                          Builder(builder: (_) {
                            final job = jobFor(o);
                            final late = workerLate(o, job, today);
                            return InkWell(
                                mouseCursor: SystemMouseCursors.click,
                                hoverColor: colors.primary.withAlpha(22),
                                onTap: () => orderDetail(o),
                                child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 12),
                                    decoration: BoxDecoration(
                                        border: Border(
                                            top: BorderSide(color: border))),
                                    child: Row(children: [
                                      Expanded(
                                          flex: 3,
                                          child: Row(children: [
                                            if (wide) ...[
                                              CircleAvatar(
                                                  radius: 17,
                                                  backgroundColor:
                                                      accent(deskStage(o, job))
                                                          .withAlpha(
                                                              dark ? 40 : 22),
                                                  child: Text(
                                                      customerName(o)
                                                          .trim()
                                                          .characters
                                                          .take(1)
                                                          .toString(),
                                                      style: theme
                                                          .textTheme.labelLarge
                                                          ?.copyWith(
                                                              color: accent(
                                                                  deskStage(o,
                                                                      job))))),
                                              const SizedBox(width: 10)
                                            ],
                                            Expanded(
                                                child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                  Text(customerName(o),
                                                      maxLines: 2,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: theme
                                                          .textTheme.bodyMedium
                                                          ?.copyWith(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600)),
                                                  Text(
                                                      [
                                                        '#${o["number"]}',
                                                        if (val(o, 'colour')
                                                            .isNotEmpty)
                                                          val(o, 'colour')
                                                      ].join(' · '),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      textDirection:
                                                          TextDirection.ltr,
                                                      style: theme
                                                          .textTheme.bodySmall
                                                          ?.copyWith(
                                                              color: muted))
                                                ]))
                                          ])),
                                      if (showPrice)
                                        Expanded(
                                            flex: 2,
                                            child: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 6),
                                                child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(fmt(o['price']),
                                                          textDirection:
                                                              TextDirection.ltr,
                                                          style: theme.textTheme
                                                              .titleSmall),
                                                      if (book != null &&
                                                          o['status'] !=
                                                              'Cancelled')
                                                        Text(
                                                            [
                                                              tr(
                                                                  context,
                                                                  book.status(
                                                                      o)),
                                                              if (book.due(o) >
                                                                  0)
                                                                fmt(book.due(
                                                                        o) /
                                                                    100)
                                                            ].join(' · '),
                                                            style: theme
                                                                .textTheme
                                                                .bodySmall
                                                                ?.copyWith(
                                                                    color: book.due(
                                                                                o) >
                                                                            0
                                                                        ? colors
                                                                            .error
                                                                        : colors
                                                                            .primary))
                                                    ]))),
                                      statusCell(deskStage(o, job)),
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
                                          date: true,
                                          bold: late),
                                      cell(val(o, 'due_date'),
                                          late: overdue(o), date: true),
                                      SizedBox(
                                          width: 25,
                                          child: Icon(Icons.arrow_forward_ios,
                                              size: 14, color: muted))
                                    ])));
                          })
                      ]);
                    })),
            ]);
    return LayoutBuilder(builder: (_, box) {
      final extended = box.maxWidth >= 960;
      const destinations = [
        ('Home', Icons.dashboard_outlined),
        ('Orders', Icons.receipt_long_outlined),
        ('Customers', Icons.people_outline),
        ('Team', Icons.badge_outlined),
        ('Reports', Icons.bar_chart),
      ];
      return ColoredBox(
          color: canvas,
          child: Row(children: [
            SizedBox(
              key: const ValueKey('desktop-sidebar'),
              width: extended ? 224 : 66,
              child: Material(
                  color:
                      dark ? const Color(0xff0a202e) : const Color(0xff102e3d),
                  child: ListView(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 16),
                    children: [
                      if (extended) ...[
                        Padding(
                            padding: const EdgeInsets.fromLTRB(12, 5, 12, 19),
                            child: Row(children: [
                              const Icon(Icons.storefront_outlined,
                                  color: Color(0xff8bdecb), size: 21),
                              const SizedBox(width: 12),
                              Expanded(
                                  child: Text(val(settings, 'name'),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(color: Colors.white)))
                            ])),
                        const Divider(height: 1, color: Color(0x24ffffff)),
                        const SizedBox(height: 16)
                      ],
                      for (var i = 0; i < destinations.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: Tooltip(
                            message: tr(context, destinations[i].$1),
                            child: Semantics(
                              selected: i == tab,
                              button: true,
                              child: Material(
                                color: i == tab
                                    ? const Color(0xff1a504f)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(9),
                                child: InkWell(
                                  key: ValueKey(
                                      'desktop-nav-${destinations[i].$1}'),
                                  borderRadius: BorderRadius.circular(9),
                                  hoverColor: const Color(0x22a5f6e5),
                                  mouseCursor: SystemMouseCursors.click,
                                  onTap: () => goTo(i),
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(
                                        horizontal: extended ? 12 : 0,
                                        vertical: 13),
                                    child: Row(
                                      mainAxisAlignment: extended
                                          ? MainAxisAlignment.start
                                          : MainAxisAlignment.center,
                                      children: [
                                        Icon(destinations[i].$2,
                                            size: 21,
                                            color: i == tab
                                                ? const Color(0xff83ead4)
                                                : const Color(0xffbfd1dc)),
                                        if (extended) ...[
                                          const SizedBox(width: 12),
                                          Expanded(
                                              child: Tr(
                                            destinations[i].$1,
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(
                                              color: i == tab
                                                  ? const Color(0xff83ead4)
                                                  : const Color(0xffbfd1dc),
                                              fontWeight: i == tab
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                            ),
                                          )),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  )),
            ),
            VerticalDivider(width: 1, thickness: 1, color: border),
            Expanded(
                child: tab < 2
                    ? board()
                    : Column(children: [
                        if (tab == 2 || tab == 3 && owner)
                          Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(18, 16, 18, 0),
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
          ]));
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
  late final collection = DateTime.tryParse(val(widget.order, 'due_date'));
  late final missed = collection?.isBefore(now) ?? false;
  late final limit = missed ? null : collection;
  late DateTime due = widget.job['employee_id'] != null
      ? DateTime.tryParse(val(widget.job, 'due_date')) ?? now
      : DateTime(now.year, now.month, now.day + 2);
  @override
  void initState() {
    super.initState();
    if (due.isBefore(now)) due = now;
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
                                lastDate:
                                    limit ?? DateTime(now.year + 10, 12, 31),
                                initialDate: due.isBefore(now) ? now : due);
                            if (mounted && d != null) setState(() => due = d);
                          },
                          label: Text(
                              '${tr(context, "Worker deadline")}   ${orderDate(due)}')),
                      if (missed)
                        Tr('Collection is overdue. This changes only the worker deadline.',
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.error)),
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

class _SewingStillLife extends CustomPainter {
  const _SewingStillLife();
  @override
  void paint(Canvas c, Size size) {
    final k = (size.width / 280).clamp(0.0, size.height / 148);
    c.translate((size.width - 280 * k) / 2, (size.height - 148 * k) / 2);
    c.scale(k);
    Paint fill(int color) => Paint()..color = Color(color);
    Paint line(int color, double width) => fill(color)
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    Paint satin(Rect box, int a, int b) => Paint()
      ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(a), Color(b)]).createShader(box);
    for (final radius in [61.0, 69.0, 77.0]) {
      c.drawCircle(const Offset(142, 75), radius, line(0x3361b8a6, 1));
    }
    c.drawOval(
        const Rect.fromLTWH(35, 116, 210, 19),
        fill(0x19022e32)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    // Folded shirt with a layered collar, placket and patch pocket.
    c.save();
    c.translate(80, 20);
    c.rotate(-.12);
    final shirt = Path()
      ..moveTo(0, 19)
      ..lineTo(32, 2)
      ..lineTo(78, 2)
      ..lineTo(108, 18)
      ..lineTo(110, 104)
      ..quadraticBezierTo(110, 111, 102, 111)
      ..lineTo(7, 111)
      ..quadraticBezierTo(0, 111, 0, 104)
      ..close();
    c.drawShadow(shirt, const Color(0xff003c39), 6, false);
    c.drawPath(shirt.shift(const Offset(0, 4)), fill(0xff075651));
    c.drawPath(shirt, satin(shirt.getBounds(), 0xff5fd1b8, 0xff007265));
    c.drawLine(
        const Offset(55, 28), const Offset(55, 111), line(0x66065451, 9));
    c.drawLine(
        const Offset(54, 28), const Offset(54, 110), line(0xff69cbb5, 7));
    c.drawPath(
        Path()
          ..moveTo(30, 3)
          ..quadraticBezierTo(54, -6, 78, 3)
          ..lineTo(54, 27)
          ..close(),
        fill(0xff07534e));
    for (final flip in [false, true]) {
      c.save();
      if (flip) {
        c.translate(108, 0);
        c.scale(-1, 1);
      }
      final collar = Path()
        ..moveTo(30, 2)
        ..lineTo(54, 25)
        ..lineTo(39, 40)
        ..lineTo(19, 10)
        ..close();
      c.drawPath(collar.shift(const Offset(0, 3)), fill(0x55003e38));
      c.drawPath(collar, satin(collar.getBounds(), 0xffadf2da, 0xff4ab59e));
      c.drawLine(
          const Offset(15, 34), const Offset(12, 108), line(0x5596f6d1, 1));
      c.restore();
    }
    for (double y = 34; y < 108; y += 17) {
      c.drawCircle(Offset(54, y), 2.1, fill(0xffe9fcf5));
    }
    c.drawPath(
        Path()
          ..moveTo(70, 48)
          ..lineTo(92, 48)
          ..lineTo(92, 67)
          ..lineTo(81, 72)
          ..lineTo(70, 67)
          ..close(),
        line(0xff7cd2bb, 1));
    c.restore();
    // Thread reel and gold measuring tape.
    c.save();
    c.translate(211, 52);
    c.rotate(.12);
    for (final y in [50.0, 0.0]) {
      if (y == 0) {
        const reel = Rect.fromLTWH(2, 0, 28, 50);
        c.drawRect(reel, satin(reel, 0xff497889, 0xff0c263a));
        for (double j = 5; j < 50; j += 3) {
          c.drawLine(Offset(2, j), Offset(30, j), line(0x448dcfc7, 1));
        }
      }
      c.drawOval(Rect.fromCenter(center: Offset(16, y), width: 37, height: 11),
          fill(0xffcf9853));
      c.drawOval(
          Rect.fromCenter(center: Offset(16, y - 2), width: 37, height: 10),
          fill(0xfff6d495));
    }
    c.drawOval(const Rect.fromLTWH(10, -5, 12, 6), fill(0xff99692e));
    c.restore();
    final tape = Path()
      ..moveTo(45, 90)
      ..cubicTo(17, 147, 106, 132, 151, 115)
      ..cubicTo(199, 96, 228, 158, 259, 101);
    c.drawPath(tape.shift(const Offset(0, 3)), line(0x773f3019, 14));
    c.drawPath(tape, line(0xffffcb68, 14));
    final measure = tape.computeMetrics().first;
    for (int j = 0; j * 5 < measure.length; j++) {
      final t = measure.getTangentForOffset(j * 5.0)!;
      final n = Offset(-t.vector.dy, t.vector.dx);
      c.drawLine(t.position + n * 6, t.position + n * (j % 5 == 0 ? -2.0 : 2.0),
          line(0xff90601e, 1));
    }
    c.save();
    c.translate(49, 59);
    c.rotate(-.27);
    for (final side in [-1.0, 1.0]) {
      c.drawPath(
          Path()
            ..moveTo(0, 5)
            ..lineTo(side * 18, -37)
            ..quadraticBezierTo(side * 8, -32, 0, -5)
            ..close(),
          fill(0xff91aaa9));
      c.drawLine(Offset.zero, Offset(side * 9, 18), line(0xff153c49, 5));
      c.drawOval(
          Rect.fromCenter(center: Offset(side * 10, 26), width: 15, height: 21),
          line(0xff153c49, 5));
    }
    c.drawCircle(Offset.zero, 3, fill(0xffffd37f));
    c.restore();
  }

  @override
  bool shouldRepaint(_SewingStillLife oldDelegate) => false;
}

class _LiftCard extends StatefulWidget {
  final Widget child;
  final Color tone;
  const _LiftCard({required this.child, required this.tone});
  @override
  State<_LiftCard> createState() => _LiftCardState();
}

class _LiftCardState extends State<_LiftCard> {
  bool hover = false;
  @override
  Widget build(BuildContext context) => MouseRegion(
      onEnter: (_) => setState(() => hover = true),
      onExit: (_) => setState(() => hover = false),
      child: AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 170),
          curve: Curves.easeOut,
          transform: Matrix4.translationValues(0, hover ? -2 : 0, 0),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                    color: hover
                        ? widget.tone.withAlpha(34)
                        : const Color(0x08092c38),
                    blurRadius: hover ? 14 : 5,
                    offset: Offset(0, hover ? 6 : 2))
              ]),
          child: widget.child));
}
