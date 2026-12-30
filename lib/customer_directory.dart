import 'package:flutter/material.dart';
import 'localisation.dart';
import 'order_editor.dart';

class CustomerDirectory extends StatefulWidget {
  const CustomerDirectory({
    super.key,
    required this.customers,
    required this.orders,
    required this.onOpen,
    this.onOrder,
  });

  final List<OrderRow> customers;
  final List<OrderRow> orders;
  final ValueChanged<OrderRow> onOpen;
  final ValueChanged<OrderRow>? onOrder;

  @override
  State<CustomerDirectory> createState() => _CustomerDirectoryState();
}

class _CustomerDirectoryState extends State<CustomerDirectory> {
  String query = '';
  String filter = 'All';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final progress = <Object, int>{};
    final ready = <Object, int>{};
    for (final order in widget.orders) {
      final id = order['customer_id'];
      if (id == null ||
          const ['Delivered', 'Cancelled'].contains(order['status'])) continue;
      final counts = order['status'] == 'Ready' ? ready : progress;
      counts[id] = (counts[id] ?? 0) + 1;
    }
    final customers =
        widget.customers.where((c) => c['archived'] != true).toList();
    final matching = customers.where((c) => matchesCustomer(c, query)).toList();
    final groups = {
      'All': matching,
      'In production':
          matching.where((c) => progress.containsKey(c['id'])).toList(),
      'Ready for pickup':
          matching.where((c) => ready.containsKey(c['id'])).toList(),
    };
    final visible = groups[filter]!;
    final header =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Flexible(
            child: Tr('Customers',
                style: theme.textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold))),
        const SizedBox(width: 10),
        DecoratedBox(
          decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(12)),
          child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              child: Text('${customers.length}',
                  style: TextStyle(color: colors.onPrimaryContainer))),
        ),
      ]),
      const SizedBox(height: 16),
      WorkspaceSearchField(
          query: query,
          hint: tr(context, 'Search name or phone number'),
          onChanged: (value) => setState(() => query = value)),
      const SizedBox(height: 10),
      SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final group in groups.entries)
              Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    showCheckmark: false,
                    label: Text(
                        '${tr(context, group.key)}  ${group.value.length}'),
                    selected: filter == group.key,
                    onSelected: (_) => setState(() => filter = group.key),
                  )),
          ])),
      const SizedBox(height: 10),
      if (visible.isEmpty)
        Center(
            child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 36),
          child: Column(children: [
            Icon(Icons.people_outline, size: 44, color: colors.primary),
            const SizedBox(height: 10),
            Tr(
                customers.isEmpty
                    ? 'Your customer list is empty'
                    : 'No matching customers',
                style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            Tr(
                customers.isEmpty
                    ? 'Save your first customer and their measurements.'
                    : 'Try another search or filter.',
                textAlign: TextAlign.center),
          ]),
        )),
    ]);
    Widget tile(OrderRow customer) {
      final id = customer['id'];
      final name = orderValue(customer, 'name').trim();
      final phone = orderValue(customer, 'phone').trim();
      final pending = progress[id] ?? 0;
      final finished = ready[id] ?? 0;
      return Card(
        key: ValueKey(id),
        elevation: 0,
        color: colors.surface,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: colors.outlineVariant.withAlpha(150))),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          hoverColor: colors.primary.withAlpha(15),
          onTap: () => widget.onOpen(customer),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 14, 8, 14),
            child: Row(children: [
              CircleAvatar(
                  backgroundColor: colors.primaryContainer,
                  foregroundColor: colors.onPrimaryContainer,
                  child: Text(name.isEmpty
                      ? '?'
                      : name.characters.first.toUpperCase())),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    if (phone.isEmpty)
                      const Tr('No phone recorded')
                    else
                      Text(phone,
                          textDirection: TextDirection.ltr,
                          style: theme.textTheme.bodyMedium),
                    const SizedBox(height: 5),
                    if (finished > 0)
                      Text('${tr(context, 'Ready for pickup')} · $finished',
                          style: theme.textTheme.labelLarge
                              ?.copyWith(color: colors.primary)),
                    if (pending > 0)
                      Text('${tr(context, 'In production')} · $pending',
                          style: theme.textTheme.labelMedium),
                    if (pending + finished == 0)
                      Tr('No open orders',
                          style: theme.textTheme.labelMedium
                              ?.copyWith(color: colors.onSurfaceVariant)),
                  ])),
              if (widget.onOrder != null)
                IconButton.filledTonal(
                    tooltip: tr(context, 'New order'),
                    icon: const Icon(Icons.add),
                    onPressed: () => widget.onOrder!(customer))
              else
                const Icon(Icons.arrow_forward_ios, size: 16),
            ]),
          ),
        ),
      );
    }

    return Center(
        child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1340),
            child: LayoutBuilder(builder: (_, b) {
              final cols = b.maxWidth >= 1200
                  ? 3
                  : b.maxWidth >= 790
                      ? 2
                      : 1;
              return ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 112),
                  itemCount: (visible.length / cols).ceil() + 1,
                  itemBuilder: (_, index) {
                    if (index == 0) return header;
                    final start = (index - 1) * cols;
                    return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (int i = 0; i < cols; i++)
                                Expanded(
                                    child: start + i < visible.length
                                        ? tile(visible[start + i])
                                        : const SizedBox.shrink())
                            ]));
                  });
            })));
  }
}
