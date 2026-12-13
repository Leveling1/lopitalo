import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/features/settings/domain/entities/settings_data.dart';
import '../../settings_test_stack.dart';

void main() {
  late SettingsTestStack s;
  setUp(() async => s = await SettingsTestStack.create());
  tearDown(() => s.dispose());
  test(
    'chaque écriture vérifie sa permission avant de toucher SQLite',
    () async {
      final first = (await s.source.readSettingsData()).levels.first;
      s.permissions({});
      expect(
        (await s.savePriority(first)).fold((f) => f, (_) => null),
        isA<PermissionFailure>(),
      );
      expect(
        (await s.saveRole(
          const SettingsRole(id: '', name: 'Test', permissions: {}),
        )).fold((f) => f, (_) => null),
        isA<PermissionFailure>(),
      );
      expect(
        (await s.saveShifts((7, 19))).fold((f) => f, (_) => null),
        isA<PermissionFailure>(),
      );
      expect((await s.setTextSize(1)).isRight(), isTrue);
    },
  );
  test('users.manage et settings.manage sont distinctes', () async {
    final first = (await s.source.readSettingsData()).levels.first;
    s.permissions({Permissions.usersManage});
    expect((await s.savePriority(first)).isLeft(), isTrue);
    s.permissions({Permissions.settingsManage});
    expect(
      (await s.saveRole(
        const SettingsRole(id: '', name: 'Test', permissions: {}),
      )).isLeft(),
      isTrue,
    );
    expect((await s.savePriority(first)).isRight(), isTrue);
  });
  test(
    'rejette noms, délais, permissions, heures et tailles invalides',
    () async {
      final first = (await s.source.readSettingsData()).levels.first;
      final db = s.clinic.t.manager.db;
      final before = (await db.select(db.ops).get()).length;
      for (final level in [
        AlarmLevel(' ', PriorityTone.urgent, '', id: first.id),
        AlarmLevel(
          'Test',
          PriorityTone.urgent,
          '',
          id: first.id,
          delayMinutes: -1,
        ),
        AlarmLevel(
          'Test',
          PriorityTone.urgent,
          '',
          id: first.id,
          delayMinutes: 0,
        ),
      ]) {
        expect(
          (await s.savePriority(level)).fold((f) => f, (_) => null),
          isA<ValidationFailure>(),
        );
      }
      for (final role in [
        const SettingsRole(id: '', name: ' ', permissions: {}),
        const SettingsRole(
          id: '',
          name: 'Test',
          permissions: {'permission.inconnue'},
        ),
      ]) {
        expect(
          (await s.saveRole(role)).fold((f) => f, (_) => null),
          isA<ValidationFailure>(),
        );
      }
      for (final hours in [(-1, 18), (6, 24), (6, 6)]) {
        expect(
          (await s.saveShifts(hours)).fold((f) => f, (_) => null),
          isA<ValidationFailure>(),
        );
      }
      for (final size in [-1, 3]) {
        expect(
          (await s.setTextSize(size)).fold((f) => f, (_) => null),
          isA<ValidationFailure>(),
        );
      }
      expect((await db.select(db.ops).get()).length, before);
    },
  );
  test('persiste les heures et la taille avec les use cases', () async {
    expect((await s.saveShifts((8, 20))).isRight(), isTrue);
    expect((await s.setTextSize(2)).isRight(), isTrue);
    final data = await s.source.readSettingsData();
    expect((data.dayShiftHour, data.nightShiftHour, data.textSize), (8, 20, 2));
    s.clinic.current.clear();
    expect(
      (await s.setTextSize(1)).fold((f) => f, (_) => null),
      isA<PermissionFailure>(),
    );
  });
  test('le lot valide tous les brouillons avant toute écriture', () async {
    final before = (await s.source.readSettingsData()).levels.first;
    final result = await s.savePriorities([
      AlarmLevel('Valide', before.tone, '', id: before.id),
      AlarmLevel(' ', before.tone, '', id: before.id),
    ]);
    expect(result.fold((f) => f, (_) => null), isA<ValidationFailure>());
    expect((await s.source.readSettingsData()).levels.first, before);
    s.permissions({});
    expect(
      (await s.savePriorities([])).fold((f) => f, (_) => null),
      isA<PermissionFailure>(),
    );
  });
}
