part of 'main.dart';

bool finishedJob(RowData order) =>
    const ['Ready', 'Delivered'].contains(order['status']);

extension _WorkerCards on _WorkspaceState {
  Widget workerGrid() {
    final theme = Theme.of(context), c = theme.colorScheme;
    final byWorker = <dynamic, List<RowData>>{};
    for (final o in orders) {
      if (o['employee_id'] != null &&
          (finishedJob(o) || ['New', 'In progress'].contains(shopStatus(o)))) {
        (byWorker[o['employee_id']] ??= []).add(o);
      }
    }
    final query = normalizeOrderNumber(search).toLowerCase();
    final visible = employees.where((e) => normalizeOrderNumber(
            "${val(e, 'name')} ${val(e, 'phone')} ${tr(context, val(e, 'role_name'))}")
        .toLowerCase()
        .contains(query));
    Widget tile(RowData e) {
      final work = byWorker[e['id']] ?? [];
      final done = work.where(finishedJob).toList(),
          ongoing = work.where((o) => !finishedJob(o)).toList()
            ..sort((a, b) => workerDate(a).compareTo(workerDate(b)));
      done.sort((a, b) => val(b, 'created_at').compareTo(val(a, 'created_at')));
      Widget stat(String label, int n, Color color) => Expanded(
          child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14)),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$n',
                        style: theme.textTheme.headlineSmall?.copyWith(
                            color: color, fontWeight: FontWeight.bold)),
                    Tr(label)
                  ])));
      return Card(
          key: ValueKey('worker-${e["id"]}'),
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
              onTap: () => workerHistory(e, ongoing, done),
              child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(children: [
                    Row(children: [
                      CircleAvatar(
                          backgroundColor: c.primaryContainer,
                          child: Text(
                              val(e, 'name').characters.take(1).toString())),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text(val(e, 'name'),
                                style: theme.textTheme.titleMedium),
                            Text(tr(context, val(e, 'role_name'))),
                            if (!desk)
                              Tr(e['user_id'] == null
                                  ? 'Managed by shop'
                                  : 'Connected account'),
                            if (val(e, 'phone').isNotEmpty)
                              Text(val(e, 'phone'),
                                  textDirection: TextDirection.ltr)
                          ])),
                      if (owner)
                        IconButton(
                            onPressed: () => employeeForm(e),
                            tooltip: tr(context, 'Edit employee'),
                            icon: const Icon(Icons.edit_outlined)),
                      if (!desk && owner && e['user_id'] == null)
                        IconButton(
                            onPressed: () => invite(e),
                            tooltip: tr(context, 'Invite employee'),
                            icon: const Icon(Icons.person_add_alt)),
                      const Icon(Icons.chevron_right, size: 20)
                    ]),
                    const SizedBox(height: 16),
                    Row(children: [
                      stat('Ongoing', ongoing.length, c.tertiary),
                      const SizedBox(width: 10),
                      stat('Completed jobs', done.length, c.primary)
                    ])
                  ]))));
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      heading('Team', 'Manage your employees and assigned work'),
      if (employees.isEmpty)
        emptyState(Icons.badge_outlined, 'No employees yet',
            'Add your first employee to assign tailoring jobs.',
            actionLabel: owner ? 'Add employee' : null,
            onAction: owner ? () => employeeForm() : null)
      else ...[
        searchBox('Search workers'),
        const SizedBox(height: 16),
        if (visible.isEmpty)
          emptyState(Icons.person_search_outlined, 'No matching workers',
              'Try another search or filter.'),
        LayoutBuilder(builder: (_, box) {
          final columns = ((box.maxWidth + 16) / 330).floor().clamp(1, 3);
          return Wrap(spacing: 16, runSpacing: 16, children: [
            for (final e in visible)
              SizedBox(
                  width: (box.maxWidth + 16) / columns - 16, child: tile(e))
          ]);
        })
      ]
    ]);
  }

  String workerDate(RowData o) {
    final deadline = jobFor(o)?['due_date']?.toString() ?? '';
    return deadline.isEmpty ? val(o, 'due_date') : deadline;
  }

  Future<void> workerHistory(
      RowData e, List<RowData> ongoing, List<RowData> done) async {
    final result = await showDialog<RowData>(
        context: context,
        builder: (ctx) {
          Widget list(List<RowData> rows) => rows.isEmpty
              ? const Center(child: Tr('No jobs yet'))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: rows.length,
                  itemBuilder: (_, i) {
                    final o = rows[i];
                    final theme = Theme.of(ctx);
                    final finished = finishedJob(o);
                    final deadline = workerDate(o);
                    final late = !finished &&
                        deadline.isNotEmpty &&
                        deadline.compareTo(dateNow()) < 0;
                    final shades = <String>{
                      for (var n = 0; n < pieceCount(o); n++)
                        val(pieceAt(o, n), 'colour')
                    }..remove('');
                    return Card(
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                            onTap: () => Navigator.pop(ctx, o),
                            child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(children: [
                                        Expanded(
                                            child: Text(
                                                '#${o['number']}  ·  ${customerName(o)}',
                                                style: theme
                                                    .textTheme.titleMedium)),
                                        const Icon(Icons.chevron_right)
                                      ]),
                                      const SizedBox(height: 6),
                                      Text(
                                          [
                                            '${tr(ctx, val(o, 'garment'))} × ${o['quantity']}',
                                            ...shades
                                          ].join('  ·  '),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis),
                                      const SizedBox(height: 10),
                                      Wrap(
                                          spacing: 8,
                                          runSpacing: 6,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: [
                                            statusPill(val(o, 'status')),
                                            if (late) statusPill('Overdue'),
                                            if (!finished &&
                                                jobFor(o)?['due_date'] != null)
                                              Text(
                                                  "${tr(ctx, 'Worker deadline')} · $deadline",
                                                  style: theme
                                                      .textTheme.bodySmall),
                                            Text(
                                                "${tr(ctx, 'Collection date')} · ${val(o, 'due_date')}",
                                                style:
                                                    theme.textTheme.bodySmall)
                                          ])
                                    ]))));
                  });
          return Dialog(
              insetPadding: const EdgeInsets.all(18),
              child: SizedBox(
                  width: 650,
                  height: 520,
                  child: DefaultTabController(
                      length: 2,
                      initialIndex: ongoing.isEmpty && done.isNotEmpty ? 1 : 0,
                      child: Column(children: [
                        ListTile(
                            leading: const Icon(Icons.badge_outlined),
                            title: Text(val(e, 'name')),
                            subtitle: Text(tr(ctx, val(e, 'role_name'))),
                            trailing: const CloseButton()),
                        TabBar(
                            isScrollable: true,
                            tabAlignment: TabAlignment.start,
                            tabs: [
                              Tab(
                                  text:
                                      '${tr(ctx, 'Ongoing')} (${ongoing.length})'),
                              Tab(
                                  text:
                                      '${tr(ctx, 'Completed jobs')} (${done.length})')
                            ]),
                        Expanded(
                            child: TabBarView(
                                children: [list(ongoing), list(done)]))
                      ]))));
        });
    if (mounted && result != null) await orderDetail(result);
  }
}
