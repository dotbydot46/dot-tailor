import 'package:flutter/material.dart';
import 'localisation.dart';

int pieceCount(Map order) => order['pieces'] is Map
    ? (int.tryParse('${order['quantity']}') ?? 1).clamp(1, 1000)
    : 1;

Map<String, dynamic> pieceAt(Map<String, dynamic> source, int index) {
  final pieces = source['pieces'];
  final variant = pieces is Map ? pieces['$index'] : null;
  if (variant is! Map) return source;
  return {
    ...source,
    for (final k in ['snapshot', 'notes', 'colour'])
      if (variant.containsKey(k)) k: variant[k]
  };
}

class PieceStrip extends StatefulWidget {
  final Map<String, dynamic> order;
  final int? selected;
  final ValueChanged<int> onTap;
  const PieceStrip(
      {super.key, required this.order, required this.onTap, this.selected});
  @override
  State<PieceStrip> createState() => _PieceStripState();
}

class _PieceStripState extends State<PieceStrip> {
  static const pageSize = 6;
  int page = 0;
  @override
  Widget build(BuildContext context) {
    final count = pieceCount(widget.order);
    if (count < 2) return const SizedBox.shrink();
    final theme = Theme.of(context), c = theme.colorScheme;
    final last = (count - 1) ~/ pageSize;
    final current = page.clamp(0, last);
    final start = current * pageSize, end = (start + pageSize).clamp(0, count);
    Widget tile(int index) {
      final item = pieceAt(widget.order, index);
      final colour = (item['colour'] ?? '').toString().trim();
      final custom = (widget.order['pieces'] as Map).containsKey('$index');
      final active = widget.selected == index;
      final accent = active ? c.onPrimaryContainer : c.primary;
      return Semantics(
          selected: active,
          child: Material(
              color: active ? c.primaryContainer : c.surface,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                      color: active ? c.primary : c.outlineVariant,
                      width: active ? 2 : 1)),
              child: InkWell(
                  key: ValueKey('garment-$index'),
                  onTap: () => widget.onTap(index),
                  child: Padding(
                      padding: const EdgeInsets.all(13),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Icon(
                                  active
                                      ? Icons.check_circle
                                      : Icons.checkroom_rounded,
                                  size: 20,
                                  color: accent),
                              const SizedBox(width: 7),
                              Expanded(
                                  child: Text(
                                      '${tr(context, 'Card')} ${index + 1}/$count',
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                              color: accent,
                                              fontWeight: FontWeight.bold))),
                              if (widget.selected == null)
                                Icon(Icons.edit_outlined,
                                    size: 16, color: accent)
                            ]),
                            const SizedBox(height: 9),
                            Text(
                                colour.isEmpty
                                    ? tr(context, 'Fabric colour')
                                    : colour,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: active ? accent : null)),
                            const SizedBox(height: 4),
                            Tr(
                                index == 0
                                    ? 'Measurements and design'
                                    : custom
                                        ? 'Custom details'
                                        : 'Same as card 1',
                                style: theme.textTheme.bodySmall?.copyWith(
                                    color:
                                        active ? accent : c.onSurfaceVariant))
                          ])))));
    }

    return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(
                child: Tr('Garment cards', style: theme.textTheme.titleMedium)),
            if (last > 0) ...[
              IconButton(
                  tooltip: tr(context, 'Previous cards'),
                  onPressed: current == 0
                      ? null
                      : () => setState(() => page = current - 1),
                  icon: const Icon(Icons.chevron_left)),
              Text('${start + 1}–$end / $count',
                  textDirection: TextDirection.ltr),
              IconButton(
                  tooltip: tr(context, 'Next cards'),
                  onPressed: current == last
                      ? null
                      : () => setState(() => page = current + 1),
                  icon: const Icon(Icons.chevron_right)),
            ]
          ]),
          const SizedBox(height: 10),
          LayoutBuilder(builder: (ctx, box) {
            final minWidth =
                MediaQuery.textScalerOf(ctx).scale(14) > 18 ? 240 : 174;
            final cols = ((box.maxWidth + 10) / (minWidth + 10))
                .floor()
                .clamp(1, (end - start).clamp(1, 3));
            return Wrap(spacing: 10, runSpacing: 10, children: [
              for (var i = start; i < end; i++)
                SizedBox(width: (box.maxWidth + 10) / cols - 10, child: tile(i))
            ]);
          })
        ]));
  }
}
