import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/features/alerts/data/repositories/alerts_repository_impl.dart';
import '../../../../support/clinic_stack.dart';
import '../../alerts_test_stack.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/features/alerts/domain/usecases/alerts_usecases.dart';

void main() {
  test(
    'préférences appareil permises au soignant sans gestion des alarmes',
    () async {
      final stack = await ClinicStack.create();
      addTearDown(stack.dispose);
      final account = stack.current.value;
      final source = alertsSource(stack);
      final data = await source.readData();
      stack.current.value = CurrentAccount(
        accountId: account.accountId,
        establishmentId: account.establishmentId,
        permissions: {Permissions.patientRead},
        wholeEstablishment: true,
        unitIds: {},
      );
      final toggle = SetAlertRule(AlertsRepositoryImpl(source), stack.current);
      expect((await toggle(data.soundSettings.first)).isRight(), isTrue);
      expect((await source.readData()).soundSettings.first.value, isFalse);
      expect((await toggle(data.settings.first)).isLeft(), isTrue);
    },
  );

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
