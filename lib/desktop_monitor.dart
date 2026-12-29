part of 'main.dart';

// Explicit allow-list. No contact details, measurements, notes or financial data.
RowData monitorSnapshot(LocalShop db) {
  final customers = {
    for (final c in db.list('customers')) c['id']: c['full_name']
  };
  final workers = {for (final e in db.list('employees')) e['id']: e['name']};
  final jobs = desktopJobs(db.items);
  return {
    'name': db.shop!['name'],
    'orders': [
      for (final o in db.list('orders'))
        if (!['Delivered', 'Cancelled'].contains(o['status']))
          {
            'number': o['number'],
            'customer': customers[o['customer_id']],
            'worker': workers[o['employee_id']],
            'garment': o['garment'],
            'quantity': o['quantity'],
            'stage': deskStage(o, jobs[o['id']]),
            'due': o['due_date'],
            'workerDue': jobs[o['id']]?['due_date']
          }
    ]
  };
}

// Persist the exact outstanding request before sending. A lost reply or restart
// replays the same revision before publishing any later edits.
class MonitorSync {
  final LocalShop db;
  final Future<bool> Function(RowData) send;
  MonitorSync(this.db, this.send);
  RowData? get link => db.list('monitor').firstOrNull;
  bool closed = false;
  bool busy = false;
  void enable(String uid) {
    if (link?['owner'] != null) return;
    db.save(
        'monitor',
        {
          'owner': uid,
          'source': const Uuid().v4(),
          'sent': null,
          'revision': null,
          'pending': null,
          'remove': false
        },
        link?['id']);
  }

  void stop() {
    final l = link!;
    db.save('monitor', {'remove': true}, l['id']);
  }

  Future<String> run(String? uid) async {
    if (busy) return 'Syncing';
    busy = true;
    try {
      while (!closed) {
        final l = link;
        if (l == null || l['owner'] == null) return 'This PC only';
        if (uid != l['owner']) return 'Sign in to sync';
        final removing = l['remove'] == true;
        var pending = l['pending'] as Map?;
        if (!removing && pending == null) {
          final data = monitorSnapshot(db);
          if (jsonEncode(data) == l['sent']) return 'Synced';
          pending = {'revision': const Uuid().v4(), 'data': data};
          db.save('monitor', {'pending': pending}, l['id']);
        }
        final ok = await send({
          'p_source': l['source'],
          'p_owner': uid,
          'p_previous': l['revision'],
          'p_revision': pending?['revision'],
          'p_data': removing ? null : pending?['data']
        }).timeout(const Duration(seconds: 15));
        if (closed) return 'Pending sync';
        if (!ok) return 'Sync conflict';
        if (removing) {
          db.save(
              'monitor',
              {
                'owner': null,
                'pending': null,
                'sent': null,
                'revision': null,
                'remove': false
              },
              l['id']);
          return 'This PC only';
        }
        db.save(
            'monitor',
            {
              'pending': null,
              'sent': jsonEncode(pending!['data']),
              'revision': pending['revision']
            },
            l['id']);
      }
    } catch (_) {
      return 'Pending sync';
    } finally {
      busy = false;
    }
    return 'Pending sync';
  }
}

class _MonitorChip extends StatefulWidget {
  final LocalShop db;
  const _MonitorChip(this.db);
  @override
  State<_MonitorChip> createState() => _MonitorChipState();
}

class _MonitorChipState extends State<_MonitorChip> {
  late final sync = MonitorSync(widget.db, (args) async {
    if (mounted) setState(() => status = 'Syncing');
    return await api.rpc('publish_desktop', params: args) == true;
  });
  String status = 'This PC only';
  Timer? timer;
  User? get user => url.isEmpty || key.isEmpty ? null : api.auth.currentUser;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 20), (_) => tick());
    scheduleMicrotask(tick);
  }

  @override
  void didUpdateWidget(_MonitorChip old) {
    super.didUpdateWidget(old);
    scheduleMicrotask(tick);
  }

  @override
  void dispose() {
    timer?.cancel();
    sync.closed = true;
    super.dispose();
  }

  Future<void> tick() async {
    if (!mounted || sync.busy || sync.link?['owner'] == null) return;
    final result = await sync.run(user?.id);
    if (mounted && status != result) setState(() => status = result);
  }

  Future<void> configure() async {
    final l = sync.link;
    final linked = l?['owner'] != null;
    final current = user;
    final matches = current != null && (!linked || current.id == l?['owner']);
    final action = await stableDialog<String>(
        context,
        (ctx) => AlertDialog(
                title: const Tr('Mobile view'),
                content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (current != null)
                        Text(current.email ?? '',
                            textDirection: TextDirection.ltr),
                      const SizedBox(height: 10),
                      const Tr(
                          'Share active orders, names and deadlines with this account. Editing stays on this PC.'),
                      if (!matches)
                        const Tr(
                            'Sign in with the same account on both devices, then open the local shop.'),
                      if (l?['remove'] == true) const Tr('Removal pending'),
                      if (status == 'Sync conflict')
                        const Tr(
                            'Another copy changed this view. Your local orders are safe.'),
                    ]),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Tr('Close')),
                  if (linked && l?['remove'] != true)
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, 'stop'),
                        child: const Tr('Stop sharing')),
                  if (matches)
                    FilledButton(
                        onPressed: () => Navigator.pop(ctx, 'send'),
                        child: Tr(linked ? 'Refresh' : 'Enable mobile view')),
                ]));
    if (!mounted || action == null) return;
    if (action == 'stop') {
      sync.stop();
    } else if (!linked && current != null && current.id == user?.id) {
      sync.enable(current.id);
    }
    await tick();
  }

  @override
  Widget build(BuildContext context) {
    final active = status == 'Synced';
    final pending = status != 'This PC only' && !active;
    return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: ActionChip(
            tooltip: tr(context, 'Mobile view'),
            avatar: Icon(
                active
                    ? Icons.cloud_done_outlined
                    : pending
                        ? Icons.cloud_queue
                        : Icons.computer,
                size: 17,
                color: active
                    ? Colors.teal
                    : pending
                        ? Colors.orange.shade700
                        : null),
            label: Tr(status),
            onPressed: configure));
  }
}

class DesktopOrders extends StatefulWidget {
  const DesktopOrders({super.key});
  @override
  State<DesktopOrders> createState() => _DesktopOrdersState();
}

class _DesktopOrdersState extends State<DesktopOrders> {
  final uid = api.auth.currentUser?.id;
  List<RowData>? shops;
  Timer? timer;
  bool loading = false, failed = false;
  DateTime? checked;
  @override
  void initState() {
    super.initState();
    refresh();
    timer = Timer.periodic(const Duration(seconds: 20), (_) => refresh());
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> refresh() async {
    if (loading || uid == null) return;
    loading = true;
    try {
      final result = rows(await api
          .from('desktop_monitors')
          .select('snapshot,published_at')
          .eq('owner_id', uid!)
          .eq('revoked', false)
          .order('published_at')
          .timeout(const Duration(seconds: 15)));
      if (mounted && api.auth.currentUser?.id == uid)
        setState(() {
          shops = result;
          failed = false;
          checked = DateTime.now();
        });
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      loading = false;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Tr('Desktop orders'), actions: [
        IconButton(onPressed: refresh, icon: const Icon(Icons.refresh))
      ]),
      body: StreamBuilder<AuthState>(
          stream: api.auth.onAuthStateChange,
          builder: (ctx, _) {
            if (uid == null || api.auth.currentUser?.id != uid)
              return const Center(child: Tr('Sign in to sync'));
            if (shops == null && !failed)
              return const Center(child: CircularProgressIndicator());
            return RefreshIndicator(
                onRefresh: refresh,
                child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (failed)
                        const Card(
                            child: ListTile(
                                leading: Icon(Icons.cloud_off),
                                title: Tr(
                                    'Refresh failed. Showing last available data.')))
                      else if (checked != null)
                        Text(
                            '${tr(context, "Last refreshed")}  ${TimeOfDay.fromDateTime(checked!).format(context)}'),
                      if (shops?.isEmpty == true)
                        const Padding(
                            padding: EdgeInsets.symmetric(vertical: 30),
                            child: Tr(
                                'On the PC, open your local shop and select This PC only to enable mobile view.')),
                      for (final s in shops ?? <RowData>[])
                        if (s['snapshot'] is Map)
                          MonitorPanel(Map<String, dynamic>.from(s['snapshot']),
                              val(s, 'published_at')),
                    ]));
          }));
}

class MonitorPanel extends StatelessWidget {
  final RowData data;
  final String stamp;
  const MonitorPanel(this.data, this.stamp, {super.key});
  @override
  Widget build(BuildContext context) {
    final today = dateNow();
    final orders = rows(data['orders'] ?? []);
    String deadline(RowData o) {
      final worker = val(o, 'workerDue'), due = val(o, 'due');
      return o['stage'] == 'With worker' &&
              worker.isNotEmpty &&
              worker.compareTo(due) < 0
          ? worker
          : due;
    }

    orders.sort((a, b) => deadline(a).compareTo(deadline(b)));
    final late = orders.where((o) => deadline(o).compareTo(today) < 0).length;
    final colors = Theme.of(context).colorScheme;
    final date =
        DateTime.tryParse(stamp)?.toLocal().toString().substring(0, 16) ?? '';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 16),
      Card(
          color: colors.primaryContainer,
          child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(val(data, 'name'),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: colors.onPrimaryContainer,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text(
                        '${tr(context, "Active orders")}  ${orders.length}    ·    ${tr(context, "Overdue")}  $late',
                        style: TextStyle(color: colors.onPrimaryContainer)),
                    const SizedBox(height: 10),
                    Text('${tr(context, "Last desktop update")}  $date',
                        style: TextStyle(
                            color: colors.onPrimaryContainer, fontSize: 12)),
                  ]))),
      for (final o in orders)
        Builder(builder: (ctx) {
          final urgent = deadline(o).compareTo(today) < 0;
          return Card(
              child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Expanded(
                              child: Text(
                                  '#${o["number"]}  ${val(o, "customer")}',
                                  style:
                                      Theme.of(context).textTheme.titleMedium)),
                          if (urgent) Icon(Icons.schedule, color: colors.error)
                        ]),
                        Text(
                            '${tr(context, val(o, "garment"))} × ${o["quantity"]}'),
                        const Divider(),
                        Text(
                            [
                              tr(context, val(o, 'stage')),
                              if (o['worker'] != null) val(o, 'worker')
                            ].join(' · '),
                            style: TextStyle(
                                color: colors.primary,
                                fontWeight: FontWeight.bold)),
                        if (o['stage'] == 'With worker' &&
                            o['workerDue'] != null)
                          Text(
                              '${tr(context, "Worker deadline")}  ${o["workerDue"]}'),
                        Text('${tr(context, "Collection date")}  ${o["due"]}'),
                        if (urgent)
                          Tr('Overdue', style: TextStyle(color: colors.error)),
                      ])));
        })
    ]);
  }
}
