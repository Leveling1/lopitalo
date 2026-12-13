// Dart pur : noms des lits créés en série.

abstract final class BedLabels {
  static const maxBeds = 60;

  /// `A` et 3 → `A1`, `A2`, `A3`.
  static List<String> series(String prefix, int count) => [
    for (var i = 1; i <= count.clamp(0, maxBeds); i++) '${prefix.trim()}$i',
  ];
}
