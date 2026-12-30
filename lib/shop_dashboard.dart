part of 'main.dart';

bool matchesWork(RowData row, String filter, String today) {
  final status = shopStatus(row);
  final open = status != 'Delivered' && status != 'Cancelled';
  final date = val(row, 'due_date');
  switch (filter) {
    case 'All':
      return true;
    case 'Active':
      return open;
    case 'Due today':
      return open && date == today;
    case 'Overdue':
      return open &&
          row['status'] != 'Ready' &&
          date.isNotEmpty &&
          date.compareTo(today) < 0;
    default:
      return status == filter;
  }
}

class _Shirt extends CustomPainter {
  const _Shirt(this.progress);
  final double progress;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 120, size.height / 120);
    final p = Paint()
      ..color = const Color(0xff92efd5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final shirt = Path()
      ..moveTo(42, 16)
      ..lineTo(19, 27)
      ..lineTo(5, 75)
      ..lineTo(20, 81)
      ..lineTo(31, 51)
      ..lineTo(28, 103)
      ..quadraticBezierTo(60, 115, 92, 103)
      ..lineTo(89, 51)
      ..lineTo(100, 81)
      ..lineTo(115, 75)
      ..lineTo(101, 27)
      ..lineTo(78, 16)
      ..close();
    const bounds = Rect.fromLTWH(0, 0, 120, 120);
    canvas.drawCircle(
        bounds.center,
        59,
        Paint()
          ..shader = const RadialGradient(
                  colors: [Color(0x3878f3d6), Color(0x0078f3d6)])
              .createShader(bounds));
    canvas.drawPath(
        shirt,
        Paint()
          ..shader = const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0x4194f8dc), Color(0x0864cfbc)])
              .createShader(bounds));
    canvas.drawPath(
        shirt,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = Colors.white24);
    final outline = shirt.computeMetrics().first;
    canvas.drawPath(outline.extractPath(0, outline.length * progress), p);
    if (progress < 1) {
      final tip = outline.getTangentForOffset(outline.length * progress);
      if (tip != null)
        canvas.drawCircle(
            tip.position, 2.5, Paint()..color = const Color(0xffffd595));
    }
    canvas.drawLine(const Offset(8, 68), const Offset(22, 74), p);
    canvas.drawLine(const Offset(112, 68), const Offset(98, 74), p);
    canvas.drawPath(
        Path()
          ..moveTo(42, 16)
          ..lineTo(46, 9)
          ..lineTo(74, 9)
          ..lineTo(78, 16)
          ..lineTo(72, 35)
          ..lineTo(60, 24)
          ..lineTo(48, 35)
          ..close()
          ..moveTo(42, 16)
          ..lineTo(60, 24)
          ..lineTo(78, 16)
          ..moveTo(56, 28)
          ..lineTo(56, 64)
          ..lineTo(64, 64)
          ..lineTo(64, 28)
          ..moveTo(70, 43)
          ..lineTo(84, 43)
          ..lineTo(84, 55)
          ..lineTo(77, 59)
          ..lineTo(70, 55)
          ..close(),
        p);
    for (final y in [36.0, 46.0, 56.0]) {
      canvas.drawCircle(Offset(60, y), 1.1, p);
    }
    p.strokeWidth = 1;
    for (double x = 32; x < 89; x += 5) {
      final y = 103 - (x - 60) * (x - 60) / 165;
      canvas.drawLine(Offset(x, y), Offset(x + 2, y), p);
    }
  }

  @override
  bool shouldRepaint(_Shirt old) => old.progress != progress;
}

class ShopHome extends StatelessWidget {
  const ShopHome(
      {super.key,
      required this.name,
      required this.orders,
      required this.onFilter,
      required this.onCustomer,
      this.onOrder,
      this.onEmployee});
  final String name;
  final List<RowData> orders;
  final ValueChanged<String> onFilter;
  final VoidCallback onCustomer;
  final VoidCallback? onOrder, onEmployee;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final today = dateNow();
    int count(String key) =>
        orders.where((o) => matchesWork(o, key, today)).length;
    Widget tag(String key, IconData icon, Color color) => InkWell(
        onTap: () => onFilter(key),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 6),
              Expanded(
                  child: Tr(key,
                      style:
                          const TextStyle(color: Colors.white, fontSize: 13))),
              Text('${count(key)}',
                  style: TextStyle(
                      color: color, fontSize: 19, fontWeight: FontWeight.bold))
            ])));
    Widget action(
            String label, IconData icon, VoidCallback onTap, bool primary) =>
        Expanded(
            child: Material(
                color: primary
                    ? c.primary
                    : c.primaryContainer.withAlpha(
                        Theme.of(context).brightness == Brightness.dark
                            ? 70
                            : 85),
                borderRadius: BorderRadius.circular(15),
                child: InkWell(
                    onTap: onTap,
                    borderRadius: BorderRadius.circular(15),
                    child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 12),
                        child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(icon,
                                  size: 23,
                                  color: primary ? c.onPrimary : c.primary),
                              const SizedBox(height: 6),
                              Tr(label,
                                  textAlign: TextAlign.center,
                                  style: t.labelLarge?.copyWith(
                                      color:
                                          primary ? c.onPrimary : c.onSurface))
                            ])))));
    Widget work(String status, String label, IconData icon, Color color) =>
        ListTile(
            onTap: () => onFilter(status),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14),
            leading: Container(
                width: 35,
                height: 35,
                decoration: BoxDecoration(
                    color: color.withAlpha(30),
                    borderRadius: BorderRadius.circular(11)),
                child: Icon(icon, size: 19, color: color)),
            title: Tr(label, style: t.titleSmall),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              Text('${count(status)}',
                  style: t.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(width: 10),
              Icon(Icons.arrow_forward_ios, size: 14, color: c.outline)
            ]));
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(
            child: Text("${tr(context, 'Hello')}, $name",
                style: t.titleLarge?.copyWith(fontWeight: FontWeight.bold))),
        Text(today,
            textDirection: TextDirection.ltr,
            style: t.bodySmall?.copyWith(color: c.onSurfaceVariant))
      ]),
      const SizedBox(height: 14),
      TweenAnimationBuilder<double>(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 460),
          curve: Curves.easeOutCubic,
          tween: Tween(begin: 0.0, end: 1.0),
          builder: (_, v, child) => Transform.translate(
              offset: Offset(0, 10 * (1 - v)),
              child: Opacity(opacity: 0.6 + v * 0.4, child: child)),
          child: DecoratedBox(
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: const LinearGradient(
                      colors: [dotNavy, Color(0xff125e61), dotTeal],
                      begin: AlignmentDirectional.topStart,
                      end: AlignmentDirectional.bottomEnd)),
              child: Material(
                  type: MaterialType.transparency,
                  child: Padding(
                      padding: const EdgeInsets.fromLTRB(18, 14, 18, 4),
                      child: Column(children: [
                        InkWell(
                            onTap: () => onFilter('Active'),
                            child: Row(children: [
                              Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                    const Tr('Open orders',
                                        style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600)),
                                    Text('${count("Active")}',
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 42,
                                            fontWeight: FontWeight.w800,
                                            height: 1.2)),
                                  ])),
                              SizedBox.square(
                                  dimension: 98,
                                  child: RepaintBoundary(
                                      child: TweenAnimationBuilder<double>(
                                          duration:
                                              MediaQuery.disableAnimationsOf(
                                                      context)
                                                  ? Duration.zero
                                                  : const Duration(
                                                      milliseconds: 820),
                                          curve: Curves.easeInOutCubic,
                                          tween: Tween(begin: 0.0, end: 1.0),
                                          builder: (_, v, __) =>
                                              CustomPaint(painter: _Shirt(v)))))
                            ])),
                        const Divider(color: Colors.white24, height: 12),
                        Row(children: [
                          Expanded(
                              child: tag('Due today', Icons.today_outlined,
                                  const Color(0xff94f8dc))),
                          const SizedBox(width: 22),
                          Expanded(
                              child: tag('Overdue', Icons.schedule_rounded,
                                  const Color(0xffffcf95)))
                        ])
                      ]))))),
      const SizedBox(height: 14),
      IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (onOrder != null) ...[
          action('New order', Icons.add_rounded, onOrder!, true),
          const SizedBox(width: 8)
        ],
        action('New customer', Icons.person_add_alt_1_outlined, onCustomer,
            onOrder == null),
        if (onEmployee != null) ...[
          const SizedBox(width: 8),
          action('New employee', Icons.group_add_outlined, onEmployee!, false)
        ]
      ])),
      const SizedBox(height: 20),
      Tr('Work queue', style: t.titleLarge),
      const SizedBox(height: 10),
      Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: Column(children: [
            work('New', 'New orders', Icons.inbox_outlined,
                dark ? Colors.lightBlueAccent : Colors.blue.shade800),
            work('In progress', 'In progress', Icons.content_cut_rounded,
                dark ? Colors.orangeAccent : Colors.deepOrange.shade800),
            work('Completed', 'To contact', Icons.phone_in_talk_outlined,
                c.primary),
            work(
                'Awaiting collection',
                'Awaiting collection',
                Icons.shopping_bag_outlined,
                dark
                    ? Colors.purpleAccent.shade100
                    : Colors.deepPurple.shade600),
          ]))
    ]);
  }
}

// One completion per order. Delivery never changes the date of the return.
List<RowData> attachReportHistory(List<RowData> orders, List<RowData> items) {
  final byOrder = <Object, List<RowData>>{};
  for (final item in items) {
    final id = item['order_id'];
    if (id != null)
      (byOrder[id] ??= []).addAll(
          rows(item['jobs'] ?? []).where((j) => j['state'] != 'cancelled'));
  }
  return orders.map<RowData>((o) {
    final work = byOrder[o['id']] ?? <RowData>[];
    DateTime? completed;
    Object? credited;
    var complete = work.isNotEmpty;
    for (final job in work) {
      DateTime? latest;
      if (job['state'] == 'approved') {
        for (final h in rows(job['job_history'] ?? [])) {
          if (h['state'] != 'approved') continue;
          final dt = DateTime.tryParse(val(h, 'changed_at'));
          if (dt != null && (latest == null || dt.isAfter(latest))) {
            latest = dt;
            credited = h['employee_id'];
          }
        }
      }
      if (latest == null) {
        complete = false;
        continue;
      }
      if (completed == null || latest.isAfter(completed)) completed = latest;
    }
    return {
      ...o,
      'completed_at': complete ? completed?.toIso8601String() : null,
      'credited_to': credited,
      'simple': o['simple'] != false && work.length <= 1,
      if (work.length == 1) 'worker_due': work.single['due_date'],
    };
  }).toList();
}

class ShopReportData {
  final List<RowData> placed = [];
  final Map<String, int> statuses = {};
  final List<int> bins = [];
  final List<String> dates = [];
  final completedBy = <Object, int>{};
  int shared = 0, unassigned = 0, finished = 0, undated = 0;
  final assigned = <Object, int>{}, late = <Object, int>{};
  int garments = 0;
  final paid = <dynamic, num>{};
  final periodPaid = <dynamic, num>{};
  final lastPayment = <dynamic, DateTime>{};
  num received = 0, value = 0, owed = 0;
  ShopReportData(
      List<RowData> orders, List<RowData> payments, int days, DateTime now) {
    // Bucket by local calendar date. UTC midnight keeps DST from shifting day offsets.
    DateTime day(DateTime d) => DateTime.utc(d.year, d.month, d.day);
    final end = day(now);
    final start = days == 0 ? null : end.subtract(Duration(days: days - 1));
    DateTime? when(RowData row, String key) {
      final d = DateTime.tryParse(val(row, key))?.toLocal();
      return d == null ? null : day(d);
    }

    bool included(DateTime? d) =>
        start == null || (d != null && !d.isBefore(start) && !d.isAfter(end));
    for (final p in payments) {
      final amount = money(p['amount']);
      paid[p['order_id']] = (paid[p['order_id']] ?? 0) + amount;
      final date = when(p, 'paid_at');
      if (included(date)) {
        received += amount;
        final id = p['order_id'];
        periodPaid[id] = (periodPaid[id] ?? 0) + amount;
        if (date != null &&
            (lastPayment[id] == null || date.isAfter(lastPayment[id]!)))
          lastPayment[id] = date;
      }
    }
    final dateList = <DateTime>[];
    final today = now.toIso8601String().substring(0, 10);
    for (final o in orders) {
      final status = shopStatus(o);
      final person = o['employee_id'];
      if (o['status'] == 'Ready' || o['status'] == 'Delivered') {
        final date = when(o, 'completed_at');
        if (date == null) undated++;
        if (included(date)) {
          finished++;
          final id = o.containsKey('credited_to') ? o['credited_to'] : person;
          if (o['simple'] == false) {
            shared++;
          } else if (id == null) {
            unassigned++;
          } else {
            completedBy[id] = (completedBy[id] ?? 0) + 1;
          }
        }
      } else if (status != 'Cancelled' &&
          person != null &&
          o['simple'] != false) {
        assigned[person] = (assigned[person] ?? 0) + 1;
        final due = val(o, 'worker_due');
        if (due.isNotEmpty && due.compareTo(today) < 0)
          late[person] = (late[person] ?? 0) + 1;
      }
      final d = when(o, 'created_at');
      if (!included(d)) continue;
      placed.add(o);
      if (d != null) dateList.add(d);
      statuses[status] = (statuses[status] ?? 0) + 1;
      if (status == 'Cancelled') continue;
      garments += money(o['quantity']).toInt();
      final price = money(o['price']);
      value += price;
      final balance = price - (paid[o['id']] ?? 0);
      if (balance > 0) owed += balance;
    }
    dateList.sort();
    final first = start ?? dateList.firstOrNull ?? end;
    final last =
        dateList.isNotEmpty && dateList.last.isAfter(end) ? dateList.last : end;
    final span = last.difference(first).inDays + 1;
    final step = (span / 7).ceil();
    String label(DateTime d) => d.toIso8601String().substring(0, 10);
    for (int i = 0; i < span; i += step) {
      final a = first.add(Duration(days: i));
      final b = first.add(Duration(days: (i + step - 1).clamp(0, span - 1)));
      dates.add(a == b ? label(a) : '${label(a)} – ${label(b)}');
      bins.add(0);
    }
    for (final d in dateList) {
      bins[d.difference(first).inDays ~/ step]++;
    }
  }
}

class ShopReports extends StatefulWidget {
  const ShopReports(
      {super.key,
      required this.orders,
      this.customerNames,
      this.onBalances,
      this.onHistory,
      this.employees = const [],
      required this.payments,
      required this.currency});
  final List<RowData> orders;
  final List<RowData> employees;
  final Map<dynamic, String>? customerNames;
  final VoidCallback? onBalances;
  final ValueChanged<dynamic>? onHistory;
  final List<RowData>? payments;
  final String currency;
  @override
  State<ShopReports> createState() => _ShopReportsState();
}

class _ShopReportsState extends State<ShopReports> {
  int days = 7;
  int shown = 8;
  int? selected;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final data = ShopReportData(
        widget.orders, widget.payments ?? [], days, DateTime.now());
    int count(RowData e) => data.completedBy[e['id']] ?? 0;
    final team = widget.employees.toList()
      ..sort((a, b) {
        final diff = count(b).compareTo(count(a));
        return diff != 0 ? diff : val(a, 'name').compareTo(val(b, 'name'));
      });
    final known = team.map((e) => e['id']).toSet();
    final missing = data.completedBy.entries
        .where((e) => !known.contains(e.key))
        .fold<int>(0, (n, e) => n + e.value);
    final peak = data.bins.fold<int>(1, (a, b) => a > b ? a : b);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 480);
    final pick =
        selected != null && selected! < data.bins.length ? selected : null;
    Widget panel(List<Widget> children) => Card(
        margin: const EdgeInsets.only(top: 14),
        child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children)));
    Widget line(String label, String amount) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(children: [
          Expanded(child: Tr(label, style: t.bodyMedium)),
          const SizedBox(width: 8),
          Flexible(
              child: Text(amount,
                  textDirection: TextDirection.ltr,
                  style: t.titleMedium?.copyWith(fontWeight: FontWeight.bold)))
        ]));
    String cash(num n) => '${widget.currency} ${n.toStringAsFixed(2)}';
    String short(String s) => s.substring(5, 10).replaceAll('-', '/');

    final activity = panel([
      Row(children: [
        Expanded(child: Tr('Orders placed', style: t.titleMedium)),
        Text('${data.placed.length}',
            style: t.headlineMedium
                ?.copyWith(color: c.primary, fontWeight: FontWeight.w800))
      ]),
      if (data.placed.isEmpty) ...[
        const SizedBox(height: 16),
        const Tr('No orders yet')
      ] else ...[
        const SizedBox(height: 10),
        Directionality(
            textDirection: TextDirection.ltr,
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (int i = 0; i < data.bins.length; i++)
                Expanded(
                    child: Semantics(
                        button: true,
                        label: data.dates[i],
                        selected: pick == i,
                        child: Tooltip(
                            message: data.dates[i],
                            child: InkWell(
                                onTap: () => setState(
                                    () => selected = pick == i ? null : i),
                                child: Column(children: [
                                  SizedBox(
                                      height: 122,
                                      child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.end,
                                          children: [
                                            FittedBox(
                                                child: Text('${data.bins[i]}',
                                                    style: t.labelLarge)),
                                            const SizedBox(height: 5),
                                            TweenAnimationBuilder<double>(
                                                key: ValueKey('$days-$i'),
                                                tween: Tween(
                                                    begin: 0.0,
                                                    end: data.bins[i] / peak),
                                                duration: duration,
                                                curve: Curves.easeOutCubic,
                                                builder: (_, v, child) => Container(
                                                    width: 23,
                                                    height: 4 + v * 74,
                                                    decoration: BoxDecoration(
                                                        borderRadius: BorderRadius.circular(6),
                                                        color: data.bins[i] == 0
                                                            ? c.outlineVariant
                                                            : pick == null || pick == i
                                                                ? c.primary
                                                                : c.secondaryContainer)))
                                          ])),
                                  const SizedBox(height: 8),
                                  FittedBox(
                                      child: Text(short(data.dates[i]),
                                          style: t.labelSmall))
                                ])))))
            ])),
        const SizedBox(height: 10),
        Text(
            pick == null
                ? '${data.dates.first.substring(0, 10)} – ${data.dates.last.substring(data.dates.last.length - 10)}'
                : '${data.dates[pick]}  ·  ${data.bins[pick]}',
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.center,
            style: t.bodySmall),
        const Divider(height: 24),
        line('Garments ordered', '${data.garments}'),
      ]
    ]);
    final hues = [
      c.primary,
      const Color(0xff7997ed),
      const Color(0xff27b49e),
      const Color(0xffad84df),
      const Color(0xff70b4d2),
      const Color(0xffecac54),
      c.error
    ];
    const labels = [
      'New',
      'In progress',
      'Completed',
      'Awaiting collection',
      'Delivered',
      'On hold',
      'Cancelled'
    ];
    final breakdown = panel([
      Tr('Current status', style: t.titleMedium),
      Tr('Based on orders placed in this period',
          style: t.bodySmall?.copyWith(color: c.onSurfaceVariant)),
      const SizedBox(height: 14),
      Center(
          child: SizedBox.square(
              dimension: 124,
              child: Stack(alignment: Alignment.center, children: [
                SizedBox.square(
                    dimension: 108,
                    child: CircularProgressIndicator(
                        value: 1,
                        strokeWidth: 12,
                        color: c.surfaceContainerHighest)),
                if (data.placed.isNotEmpty)
                  for (int i = 0; i < labels.length; i++)
                    if (data.statuses.containsKey(labels[i]))
                      Transform.rotate(
                          angle: 6.283185307 *
                              labels.take(i).fold<int>(
                                  0, (a, s) => a + (data.statuses[s] ?? 0)) /
                              data.placed.length,
                          child: SizedBox.square(
                              dimension: 108,
                              child: CircularProgressIndicator(
                                  value: data.statuses[labels[i]]! /
                                      data.placed.length,
                                  strokeWidth: 12,
                                  backgroundColor: Colors.transparent,
                                  color: hues[i]))),
                Text('${data.placed.length}',
                    style:
                        t.headlineSmall?.copyWith(fontWeight: FontWeight.bold))
              ]))),
      const SizedBox(height: 12),
      if (data.placed.isEmpty) const Tr('No orders yet'),
      for (int i = 0; i < labels.length; i++)
        if (data.statuses.containsKey(labels[i]))
          Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                CircleAvatar(radius: 5, backgroundColor: hues[i]),
                const SizedBox(width: 9),
                Expanded(child: Tr(labels[i])),
                Text('${data.statuses[labels[i]]}', style: t.titleSmall)
              ]))
    ]);
    Widget metric(String label, String amount, IconData icon, Color tone) =>
        Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: c.outlineVariant.withAlpha(140))),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                CircleAvatar(
                    radius: 17,
                    backgroundColor: tone.withAlpha(25),
                    child: Icon(icon, color: tone, size: 18)),
                const SizedBox(width: 9),
                Expanded(
                    child: Tr(label,
                        style:
                            t.labelLarge?.copyWith(color: c.onSurfaceVariant)))
              ]),
              const SizedBox(height: 12),
              SizedBox(
                  height: 32,
                  child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(amount,
                          textDirection: TextDirection.ltr,
                          style: t.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w700))))
            ]));
    final metrics = [
      metric('Orders placed', '${data.placed.length}',
          Icons.receipt_long_outlined, c.primary),
      metric('Orders completed', '${data.finished}', Icons.task_alt_rounded,
          c.tertiary),
      if (widget.payments != null) ...[
        metric('Payments received', cash(data.received),
            Icons.account_balance_wallet_outlined, c.primary),
        metric('Still owed', cash(data.owed), Icons.pending_actions_outlined,
            data.owed > 0 ? Colors.orange.shade700 : c.outline)
      ]
    ];
    final staff = panel([
      Tr('Completed orders by employee',
          style: t.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      Tr('Returns in this period. Assigned and overdue show current work.',
          style: t.bodySmall?.copyWith(color: c.onSurfaceVariant)),
      const SizedBox(height: 14),
      if (team.isEmpty)
        const Tr('No employees yet')
      else ...[
        Row(children: [
          for (final key in ['Employee', 'Assigned', 'Completed', 'Overdue'])
            Expanded(
                flex: key == 'Employee' ? 4 : 3,
                child: Tr(key,
                    textAlign:
                        key == 'Employee' ? TextAlign.start : TextAlign.center,
                    style: t.labelMedium?.copyWith(color: c.onSurfaceVariant)))
        ]),
        for (final e in team) ...[
          const Divider(height: 20),
          Row(children: [
            Expanded(flex: 4, child: Text(val(e, 'name'), style: t.titleSmall)),
            Expanded(
                flex: 3,
                child: Text('${data.assigned[e["id"]] ?? 0}',
                    textAlign: TextAlign.center)),
            Expanded(
                flex: 3,
                child: Text('${count(e)}',
                    key: ValueKey('finished-${e["id"]}'),
                    textAlign: TextAlign.center,
                    style: t.titleMedium?.copyWith(
                        color: c.primary, fontWeight: FontWeight.bold))),
            Expanded(
                flex: 3,
                child: Text('${data.late[e["id"]] ?? 0}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: data.late.containsKey(e['id'])
                            ? c.error
                            : c.onSurfaceVariant)))
          ])
        ]
      ],
      if (data.unassigned > 0) line('Unassigned', '${data.unassigned}'),
      if (data.shared > 0) line('Multiple jobs', '${data.shared}'),
      if (missing > 0) line('Employee unavailable', '$missing'),
      if (data.undated > 0)
        line('Undated returns in all time only', '${data.undated}')
    ]);
    final book = PaymentBook(widget.orders, widget.payments ?? [], dateNow());
    Widget customerPayments() {
      final placedIds = data.placed.map((o) => o['id']).toSet();
      final rows = widget.orders
          .where((o) =>
              data.periodPaid.containsKey(o['id']) ||
              (placedIds.contains(o['id']) && shopStatus(o) != 'Cancelled'))
          .toList();
      String stamp(RowData o) =>
          data.lastPayment[o['id']]?.toIso8601String() ?? '';
      rows.sort((a, b) {
        final byPayment = stamp(b).compareTo(stamp(a));
        return byPayment != 0
            ? byPayment
            : val(b, 'created_at').compareTo(val(a, 'created_at'));
      });
      Widget entry(RowData o) {
        final id = o['id'];
        final total = money(o['price']);
        final paid = data.paid[id] ?? 0;
        final due = (total * 100).round() - (paid * 100).round();
        final cancelled = shopStatus(o) == 'Cancelled';
        final status = cancelled
            ? 'Cancelled'
            : due < 0
                ? 'Credit'
                : due == 0
                    ? (paid == 0 ? 'No charge' : 'Paid in full')
                    : paid > 0
                        ? 'Partially paid'
                        : 'Unpaid';
        final color = cancelled
            ? c.onSurfaceVariant
            : due <= 0
                ? c.primary
                : paid > 0
                    ? c.tertiary
                    : c.error;
        final date = stamp(o);
        final customer =
            widget.customerNames![o['customer_id']] ?? tr(context, 'Customer');
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Divider(height: 24),
              Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  runSpacing: 6,
                  spacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text('$customer   #${val(o, 'number')}',
                              style: t.titleSmall),
                          if (widget.onHistory != null)
                            IconButton(
                                tooltip: tr(context, 'Payment history'),
                                icon: const Icon(
                                    Icons.account_balance_wallet_outlined,
                                    size: 19),
                                onPressed: () =>
                                    widget.onHistory!(o['customer_id']))
                        ]),
                    Container(
                        decoration: BoxDecoration(
                            color: color.withAlpha(20),
                            borderRadius: BorderRadius.circular(8)),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        child: Tr(status,
                            style: t.labelMedium?.copyWith(
                                color: color, fontWeight: FontWeight.bold)))
                  ]),
              const SizedBox(height: 6),
              Wrap(spacing: 24, runSpacing: 8, children: [
                for (final item in <String, num>{
                  'Received in period': data.periodPaid[id] ?? 0,
                  'Total price': total,
                  if (!cancelled)
                    (due < 0 ? 'Credit' : 'Current balance'): due.abs() / 100
                }.entries)
                  Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            [
                              tr(context, item.key),
                              if (item.key == 'Received in period' &&
                                  date.isNotEmpty)
                                "${tr(context, 'Last payment')} ${date.substring(0, 10)}"
                            ].join(' · '),
                            style: t.bodySmall),
                        Text(cash(item.value),
                            textDirection: TextDirection.ltr,
                            style: t.titleSmall)
                      ])
              ])
            ]);
      }

      return panel([
        Tr('Customer payments', style: t.titleMedium),
        const SizedBox(height: 6),
        Tr('Orders placed or paid during this period.', style: t.bodySmall),
        if (rows.isEmpty) const Tr('No orders yet'),
        for (final o in rows.take(shown)) entry(o),
        if (rows.length > shown)
          TextButton(
              onPressed: () => setState(() => shown += 8),
              child: const Tr('Show more orders'))
      ]);
    }

    final moneyPanel = panel([
      Tr('Payment summary', style: t.titleMedium),
      const SizedBox(height: 10),
      line('Order value', cash(data.value)),
      line('Payments received', cash(data.received)),
      line('Still owed', cash(data.owed)),
      const Divider(height: 20),
      Tr('Order value and balances cover orders placed in this period. Receipts use the payment date.',
          style: t.bodySmall?.copyWith(color: c.onSurfaceVariant)),
    ]);
    return LayoutBuilder(builder: (_, box) {
      final wide = box.maxWidth >= 800;
      Widget pair(Widget left, Widget right) => wide
          ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(flex: 3, child: left),
              const SizedBox(width: 14),
              Expanded(flex: 2, child: right)
            ])
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [left, right]);
      final cols = wide
          ? metrics.length
          : box.maxWidth >= 420
              ? 2
              : 1;
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 10,
            children: [
              Tr('Reports',
                  style:
                      t.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
              Wrap(spacing: 7, runSpacing: 4, children: [
                for (final range in const {
                  1: 'Today',
                  7: 'Last 7 days',
                  30: 'Last 30 days',
                  0: 'All time'
                }.entries)
                  ChoiceChip(
                      showCheckmark: false,
                      label: Tr(range.value),
                      selected: days == range.key,
                      onSelected: (_) => setState(() {
                            days = range.key;
                            shown = 8;
                            selected = null;
                          }))
              ])
            ]),
        const SizedBox(height: 16),
        Wrap(spacing: 12, runSpacing: 12, children: [
          for (final tile in metrics)
            SizedBox(
                width: (box.maxWidth - 12 * (cols - 1)) / cols, child: tile)
        ]),
        if (widget.onBalances != null)
          panel([
            Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 16,
                runSpacing: 12,
                children: [
                  Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Tr('Collected today', style: t.titleSmall),
                        Text(
                            cash(book.today.values
                                    .fold<int>(0, (a, b) => a + b) /
                                100),
                            style: t.headlineSmall?.copyWith(
                                color: c.primary, fontWeight: FontWeight.bold)),
                        Wrap(spacing: 16, runSpacing: 4, children: [
                          for (final e in book.today.entries)
                            Text(
                                '${tr(context, e.key)}  ${cash(e.value / 100)}',
                                style: t.bodySmall)
                        ])
                      ]),
                  OutlinedButton.icon(
                      onPressed: widget.onBalances,
                      icon: const Icon(Icons.account_balance_wallet_outlined),
                      label: Text(
                          "${tr(context, 'Outstanding balances')} · ${tr(context, 'All time')}  ${cash(book.outstanding.values.fold<int>(0, (a, b) => a + b) / 100)}"))
                ])
          ]),
        pair(activity, breakdown),
        if (widget.payments != null) pair(staff, moneyPanel) else staff,
        if (widget.payments != null && widget.customerNames != null)
          customerPayments()
      ]);
    });
  }
}
