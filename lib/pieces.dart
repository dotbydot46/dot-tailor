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

class PieceStrip extends StatelessWidget {
  final Map<String, dynamic> order;
  final int? selected;
  final ValueChanged<int> onTap;
  const PieceStrip(
      {super.key, required this.order, required this.onTap, this.selected});
  @override
  Widget build(BuildContext context) {
    final count = pieceCount(order);
    if (count < 2) return const SizedBox.shrink();
    final c = Theme.of(context).colorScheme;
    return SizedBox(
        height: 102,
        child: Scrollbar(
            thumbVisibility: false,
            child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: count,
                itemExtent: 174,
                padding: const EdgeInsets.only(bottom: 10),
                itemBuilder: (context, i) {
                  final item = pieceAt(order, i);
                  final colour = item['colour']?.toString() ?? '';
                  return Card(
                      clipBehavior: Clip.antiAlias,
                      color: selected == i
                          ? c.primaryContainer
                          : c.surfaceContainerHigh,
                      child: InkWell(
                          onTap: () => onTap(i),
                          child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(children: [
                                      Expanded(
                                          child: Text(
                                              '${tr(context, 'Card')} ${i + 1}/$count',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleSmall,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis)),
                                      Icon(
                                          selected == null
                                              ? Icons.edit_outlined
                                              : selected == i
                                                  ? Icons.check_circle
                                                  : Icons.checkroom,
                                          size: 18,
                                          color: c.primary)
                                    ]),
                                    Text(
                                        colour.isEmpty
                                            ? tr(context, 'Fabric colour')
                                            : colour,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis)
                                  ]))));
                })));
  }
}
