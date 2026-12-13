import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import '../../settings_test_stack.dart';

void main() {
  late SettingsTestStack s;
  setUp(() async => s = await SettingsTestStack.create());
  tearDown(() => s.dispose());
  test('lit les réglages du compte connecté', () async {
    final result = await s.getData(NoParams());
    expect(result.isRight(), isTrue);
  });
  test('sans connexion, refuse la lecture', () async {
    s.clinic.current.clear();
    expect(
      (await s.getData(NoParams())).fold((f) => f, (_) => null),
      isA<PermissionFailure>(),
    );
  });
  test('un soignant ne lit pas les réglages administratifs', () async {
    s.permissions({Permissions.patientRead});
    final data = (await s.getData(
      NoParams(),
    )).getOrElse(() => throw StateError('lecture'));
    expect(data.levels, isEmpty);
    expect(data.roleItems, isEmpty);
    expect(data.securitySettings, isEmpty);
    expect(data.canManageSettings, isFalse);
    expect(data.canManageUsers, isFalse);
  });
  test('transmet une panne locale comme Failure', () async {
    await s.clinic.t.manager.close();
    expect(
      (await s.getData(NoParams())).fold((f) => f, (_) => null),
      isA<StorageFailure>(),
    );
  });
}
