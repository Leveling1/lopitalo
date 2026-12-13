import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/features/settings/domain/entities/settings_data.dart';
import 'package:lopitalo/features/settings/domain/usecases/settings_usecases.dart';
import '../../settings_test_stack.dart';

void main() {
  late SettingsTestStack s;
  setUp(() async => s = await SettingsTestStack.create());
  tearDown(() => s.dispose());

  test('refuse un nom vide et un type inconnu sans écriture', () async {
    final usecase = SaveSettingsService(s.repository, s.clinic.current);
    final db = s.clinic.t.manager.db;
    final before = (await db.select(db.ops).get()).length;
    for (final service in [
      const SettingsService(name: ' '),
      const SettingsService(name: 'Fictif', kind: 'invalid'),
    ]) {
      final result = await usecase(service);
      expect(result.fold((f) => f, (_) => null), isA<ValidationFailure>());
    }
    expect((await db.select(db.ops).get()).length, before);
  });

  test('exige le droit de gérer l’organisation', () async {
    s.permissions({});
    final result = await SaveSettingsService(s.repository, s.clinic.current)(
      const SettingsService(name: 'Fictif'),
    );
    expect(result.fold((f) => f, (_) => null), isA<PermissionFailure>());
  });

  test('refuse les doublons sans écriture partielle', () async {
    final usecase = SaveSettingsService(s.repository, s.clinic.current);
    expect(
      (await usecase(const SettingsService(name: 'Service fictif'))).isRight(),
      isTrue,
    );
    final result = await usecase(
      const SettingsService(name: ' service FICTIF '),
    );
    expect(result.fold((f) => f, (_) => null), isA<ValidationFailure>());
    expect(
      (await s.source.readSettingsData()).services.where(
        (u) => u.name == 'Service fictif',
      ),
      hasLength(1),
    );
  });
}
