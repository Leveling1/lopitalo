import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/features/alerts/domain/entities/discharge_calendar.dart';

void main() {
  test('jour de sortie : toute la journée, jamais fermeture du séjour', () {
    final now = DateTime(2026, 12, 13, 8);
    expect(DischargeCalendar.isDue(DateTime(2026, 12, 13, 23), now), isTrue);
    expect(DischargeCalendar.isToday(DateTime(2026, 12, 12), now), isFalse);
    expect(DischargeCalendar.isDue(DateTime(2026, 12, 14), now), isFalse);
  });

  test(
    'pas de rappel futur pour date passée, plafond des 60 jours les plus proches',
    () {
      final now = DateTime(2026, 12, 13);
      final counts = DischargeCalendar.dailyCounts([
        now.subtract(const Duration(days: 1)),
        for (var i = 100; i >= 0; i--) now.add(Duration(days: i)),
        now,
      ], now);
      expect(counts, hasLength(60));
      expect(counts.keys.first, 20261213);
      expect(counts.values.first, 2);
    },
  );
}
