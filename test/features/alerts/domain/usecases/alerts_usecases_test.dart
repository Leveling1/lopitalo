import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/features/alerts/domain/usecases/alerts_usecases.dart';

void main() {
  test('heure future : aujourd’hui ; heure passée : demain', () async {
    final now = DateTime(2026, 12, 31, 23, 30);
    final resolve = ResolveReminderTime(now: () => now);
    final today = (await resolve((
      23,
      45,
    ))).getOrElse(() => throw StateError('heure'));
    final tomorrow = (await resolve((
      0,
      15,
    ))).getOrElse(() => throw StateError('heure'));
    expect(today, DateTime(2026, 12, 31, 23, 45));
    expect(tomorrow, DateTime(2027, 1, 1, 0, 15));
    expect(
      (await resolve((23, 30))).getOrElse(() => throw StateError('heure')),
      DateTime(2027, 1, 1, 23, 30),
    );
  });
}
