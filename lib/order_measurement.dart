/// New orders need an actual saved fitting. Leave historical orders readable.
bool usableFitting(Map<String, dynamic>? record) {
  if (record == null || (record['id'] ?? '').toString().trim().isEmpty) {
    return false;
  }
  final values = record['values'];
  return values is Map &&
      values.entries.any((entry) {
        if (entry.key is! String || (entry.key as String).trim().isEmpty)
          return false;
        final n = num.tryParse(entry.value.toString());
        return n != null && n.isFinite && n > 0;
      });
}
