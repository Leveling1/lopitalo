/// Compare les numéros par valeur : 2 précède 10, A2 précède A10.
int compareLocationLabels(String left, String right) {
  final parts = RegExp(r'\d+|\D+');
  final a = parts
      .allMatches(left.toLowerCase())
      .map((m) => m.group(0)!)
      .toList();
  final b = parts
      .allMatches(right.toLowerCase())
      .map((m) => m.group(0)!)
      .toList();
  for (var i = 0; i < a.length && i < b.length; i++) {
    final x = BigInt.tryParse(a[i]);
    final y = BigInt.tryParse(b[i]);
    final order = x != null && y != null
        ? x.compareTo(y)
        : a[i].compareTo(b[i]);
    if (order != 0) return order;
  }
  final length = a.length.compareTo(b.length);
  return length != 0 ? length : left.compareTo(right);
}
