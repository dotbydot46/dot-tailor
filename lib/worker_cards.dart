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
    Widget tile(RowData e) {
      final work = byWorker[e['id']] ?? [];
      final done = work.where(finishedJob).toList(),
          ongoing = work.where((o) => !finishedJob(o)).toList();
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
                            if (val(e, 'phone').isNotEmpty)
                              Text(val(e, 'phone'),
                                  textDirection: TextDirection.ltr)
                          ])),
                      if (owner)
                        IconButton(
                            onPressed: () => employeeForm(e),
                            tooltip: tr(context, 'Edit employee'),
                            icon: const Icon(Icons.edit_outlined)),
                      const Icon(Icons.arrow_forward_ios, size: 15)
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
      LayoutBuilder(builder: (_, box) {
        final columns = ((box.maxWidth + 16) / 330).floor().clamp(1, 3);
        return Wrap(spacing: 16, runSpacing: 16, children: [
          for (final e in employees)
            SizedBox(width: (box.maxWidth + 16) / columns - 16, child: tile(e))
        ]);
      })
    ]);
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
                    return Card(
                        child: ListTile(
                            onTap: () => Navigator.pop(ctx, o),
                            title:
                                Text('#${o['number']}  ·  ${customerName(o)}'),
                            subtitle: Text(
                                '${tr(ctx, val(o, 'garment'))} × ${o['quantity']}\n${tr(ctx, 'Collection date')} · ${val(o, 'due_date')}'),
                            isThreeLine: true,
                            trailing: Icon(
                                finishedJob(o)
                                    ? Icons.check_circle_outline
                                    : Icons.schedule,
                                color: Theme.of(ctx).colorScheme.primary)));
                  });
          return Dialog(
              insetPadding: const EdgeInsets.all(18),
              child: SizedBox(
                  width: 650,
                  height: 520,
                  child: DefaultTabController(
                      length: 2,
                      child: Column(children: [
                        ListTile(
                            leading: const Icon(Icons.badge_outlined),
                            title: Text(val(e, 'name')),
                            subtitle: Text(tr(ctx, val(e, 'role_name'))),
                            trailing: const CloseButton()),
                        TabBar(tabs: [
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
