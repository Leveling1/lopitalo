/// Une prévision de sortie ne ferme jamais un séjour.
/// Les dates reçues doivent être exprimées dans le fuseau de l'établissement.
abstract final class DischargeCalendar {
  static int dayKey(DateTime date) =>
      date.year * 10000 + date.month * 100 + date.day;

  static bool isToday(DateTime planned, DateTime now) =>
      dayKey(planned) == dayKey(now);

  static bool isDue(DateTime planned, DateTime now) =>
      dayKey(planned) <= dayKey(now);

  /// Un rappel groupé par jour, sans identité de patient dans le système.
  /// Le plafond laisse de la place aux autres alertes dans la limite iOS.
  static Map<int, int> dailyCounts(Iterable<DateTime> dates, DateTime now) {
    final counts = <int, int>{};
    for (final date in dates) {
      final key = dayKey(date);
      if (key >= dayKey(now)) {
        counts.update(key, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    final keys = counts.keys.toList()..sort();
    return {for (final key in keys.take(60)) key: counts[key]!};
  }
}
