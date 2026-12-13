import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/audit/domain/entities/audit_filter.dart';
import '../../audit_test_stack.dart';

void main() {
  late AuditTestStack s;
  setUp(() async => s = await AuditTestStack.create());
  tearDown(() => s.dispose());

  void permissions(Set<String> permissions) {
    final a = s.clinic.current.value;
    s.clinic.current.value = CurrentAccount(
      accountId: a.accountId,
      establishmentId: a.establishmentId,
      permissions: permissions,
      wholeEstablishment: true,
      unitIds: const {},
    );
  }

  test('lit le journal local et transmet les erreurs de stockage', () async {
    expect((await s.getData(NoParams())).isRight(), isTrue);
    await s.clinic.t.manager.destroy();
    expect(
      (await s.getData(NoParams())).fold((f) => f, (_) => null),
      isA<StorageFailure>(),
    );
  });

  test('audit.read ne donne jamais accès aux consultations', () async {
    permissions({Permissions.auditRead});
    expect((await s.getLog(const AuditFilter())).isRight(), isTrue);
    expect((await s.getStay('absent')).isRight(), isTrue);
    expect(
      (await s.getAccesses(const AuditFilter())).fold((f) => f, (_) => null),
      isA<PermissionFailure>(),
    );
    expect(
      (await s.getByAccount('absent')).fold((f) => f, (_) => null),
      isA<PermissionFailure>(),
    );
  });

  test('audit.access.read ne donne jamais accès aux modifications', () async {
    permissions({Permissions.auditAccessRead});
    expect((await s.getAccesses(const AuditFilter())).isRight(), isTrue);
    expect((await s.getByAccount('absent')).isRight(), isTrue);
    expect(
      (await s.getData(NoParams())).fold((f) => f, (_) => null),
      isA<PermissionFailure>(),
    );
    expect(
      (await s.getLog(const AuditFilter())).fold((f) => f, (_) => null),
      isA<PermissionFailure>(),
    );
    expect(
      (await s.getStay('absent')).fold((f) => f, (_) => null),
      isA<PermissionFailure>(),
    );
  });

  test('aucune session : toutes les lectures sont refusées', () async {
    s.clinic.current.clear();
    await s.clinic.t.manager.close();
    for (final result in [
      await s.getData(NoParams()),
      await s.getLog(const AuditFilter()),
      await s.getStay('absent'),
      await s.getAccesses(const AuditFilter()),
      await s.getByAccount('absent'),
    ]) {
      expect(result.fold((f) => f, (_) => null), isA<PermissionFailure>());
    }
  });
}
