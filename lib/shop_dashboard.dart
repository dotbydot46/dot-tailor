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

class ShopReportData {
  final List<RowData> placed = [];
  final Map<String, int> statuses = {};
  final List<int> bins = [];
  final List<String> dates = [];
  final completedBy = <Object, int>{};
  int shared = 0, unassigned = 0;
  int garments = 0;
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
    final paid = <dynamic, num>{};
    for (final p in payments) {
      final amount = money(p['amount']);
      paid[p['order_id']] = (paid[p['order_id']] ?? 0) + amount;
      if (included(when(p, 'paid_at'))) received += amount;
    }
    final dateList = <DateTime>[];
    for (final o in orders) {
      final d = when(o, 'created_at');
      if (!included(d)) continue;
      placed.add(o);
      if (d != null) dateList.add(d);
      final status = shopStatus(o);
      statuses[status] = (statuses[status] ?? 0) + 1;
      if (status == 'Cancelled') continue;
      if (o['status'] == 'Ready' || o['status'] == 'Delivered') {
        final id = o['employee_id'];
        // v03_orders returns only the first job for multi-job orders.
        if (o['simple'] == false) {
          shared++;
        } else if (id == null) {
          unassigned++;
        } else {
          completedBy[id] = (completedBy[id] ?? 0) + 1;
        }
      }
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
      this.employees = const [],
      required this.payments,
      required this.currency});
  final List<RowData> orders;
  final List<RowData> employees;
  final List<RowData>? payments;
  final String currency;
  @override
  State<ShopReports> createState() => _ShopReportsState();
}

class _ShopReportsState extends State<ShopReports> {
  int days = 7;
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
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Tr('Reports',
          style: t.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 4, children: [
        for (final range in const {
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
                    selected = null;
                  }))
      ]),
      panel([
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
                                              builder: (_, v, child) =>
                                                  Container(
                                                      width: 23,
                                                      height: 4 + v * 74,
                                                      decoration: BoxDecoration(
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(6),
                                                          color: data.bins[i] ==
                                                                  0
                                                              ? c.outlineVariant
                                                              : pick == null ||
                                                                      pick == i
                                                                  ? c.primary
                                                                  : c.secondaryContainer)))
                                        ])),
                                const SizedBox(height: 8),
                                FittedBox(
                                    child: Text(short(data.dates[i]),
                                        style: t.labelSmall))
                              ]))))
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
      ]),
      panel([
        Tr('Completed orders by employee',
            style: t.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Tr('Based on orders placed in this period', style: t.bodySmall),
        const SizedBox(height: 10),
        if (team.isEmpty) const Tr('No employees yet'),
        for (final e in team)
          Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(children: [
                CircleAvatar(
                    radius: 17,
                    backgroundColor: c.primaryContainer,
                    child: Icon(Icons.person_outline,
                        size: 20, color: c.onPrimaryContainer)),
                const SizedBox(width: 12),
                Expanded(child: Text(val(e, 'name'), style: t.titleSmall)),
                const SizedBox(width: 8),
                Text('${count(e)}',
                    key: ValueKey('finished-${e["id"]}'),
                    style: t.titleLarge?.copyWith(
                        color: c.primary, fontWeight: FontWeight.bold)),
              ])),
        if (data.unassigned > 0) line('Unassigned', '${data.unassigned}'),
        if (data.shared > 0) line('Multiple jobs', '${data.shared}'),
        if (missing > 0) line('Employee unavailable', '$missing'),
      ]),
      if (widget.payments != null)
        panel([
          Tr('Payment summary', style: t.titleMedium),
          const SizedBox(height: 12),
          Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: c.primaryContainer,
                  borderRadius: BorderRadius.circular(14)),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Tr('Payments received',
                        style: TextStyle(color: c.onPrimaryContainer)),
                    const SizedBox(height: 5),
                    Text(cash(data.received),
                        textDirection: TextDirection.ltr,
                        style: t.headlineSmall?.copyWith(
                            color: c.onPrimaryContainer,
                            fontWeight: FontWeight.bold))
                  ])),
          const SizedBox(height: 8),
          line('Order value', cash(data.value)),
          line('Still owed', cash(data.owed)),
          const Divider(height: 20),
          Tr('Report basis',
              style: t.bodySmall?.copyWith(color: c.onSurfaceVariant)),
        ]),
      if (data.placed.isNotEmpty)
        panel([
          Tr('Current status', style: t.titleMedium),
          for (final status in [
            'New',
            'In progress',
            'Completed',
            'Awaiting collection',
            'Delivered',
            'On hold',
            'Cancelled'
          ])
            if (data.statuses.containsKey(status)) ...[
              line(status, '${data.statuses[status]}'),
              LinearProgressIndicator(
                  value: data.statuses[status]! / data.placed.length,
                  minHeight: 7,
                  borderRadius: BorderRadius.circular(8),
                  color: status == 'Cancelled' ? c.error : c.primary,
                  backgroundColor: c.surfaceContainerHighest),
              const SizedBox(height: 6)
            ]
        ])
    ]);
  }
}
