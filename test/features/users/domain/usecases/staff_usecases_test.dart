import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';
import 'package:lopitalo/features/users/domain/repositories/users_repository.dart';
import 'package:lopitalo/features/users/domain/usecases/staff_usecases.dart';

class _Repo implements UsersRepository {
  @override
  Future<Either<Failure, IssuedCode>> publishInvitation(
    IssuedCode issued,
  ) async => Right(issued);
  int calls = 0;

  @override
  Future<Either<Failure, IssuedCode>> createAccount(NewStaff staff) async {
    calls++;
    return const Left(StorageFailure());
  }

  @override
  Future<Either<Failure, StaffData>> getStaffData(String? id) async {
    calls++;
    return const Left(StorageFailure());
  }

  @override
  Future<Either<Failure, IssuedCode>> issueCode(String id) async {
    calls++;
    return const Left(StorageFailure());
  }

  @override
  Future<Either<Failure, Unit>> setSuspended(String id, bool s) async {
    calls++;
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> updateAssignment(StaffAssignment a) async {
    calls++;
    return const Right(unit);
  }
}

CurrentAccountHolder _as(Set<String> permissions) =>
    CurrentAccountHolder()
      ..value = CurrentAccount(
        accountId: 'moi',
        establishmentId: 'etab',
        permissions: permissions,
        wholeEstablishment: true,
        unitIds: const {},
      );

const _staff = NewStaff(
  lastName: 'Nouveau',
  firstName: 'Bob',
  phone: null,
  roleId: 'role',
  unitIds: {},
);

void main() {
  test('sans « Gérer le personnel » : refus, rien n’est écrit', () async {
    final repo = _Repo();
    final result = await CreateStaffAccount(
      repo,
      _as({Permissions.patientRead}),
    )(_staff);
    expect(result.swap().toOption().toNullable(), isA<PermissionFailure>());
    expect(repo.calls, 0);
  });

  test('personne connecté : refus', () async {
    final repo = _Repo();
    final result = await GetStaffData(repo, CurrentAccountHolder())(null);
    expect(result.isLeft(), isTrue);
    expect(repo.calls, 0);
  });

  test('nom manquant', () async {
    final result =
        await CreateStaffAccount(_Repo(), _as({Permissions.usersManage}))(
          const NewStaff(
            lastName: ' ',
            firstName: 'Bob',
            phone: null,
            roleId: 'r',
            unitIds: {},
          ),
        );
    expect(result.swap().toOption().toNullable(), isA<ValidationFailure>());
  });

  test('on ne se suspend pas soi-même', () async {
    final repo = _Repo();
    final result = await SetAccountSuspended(
      repo,
      _as({Permissions.usersManage}),
    )(const SuspensionParams('moi', suspended: true));
    expect(result.isLeft(), isTrue);
    expect(repo.calls, 0);
  });

  group('modifier le rôle et les services', () {
    test('sans « Gérer le personnel » : refus', () async {
      final repo = _Repo();
      final result = await UpdateStaffAssignment(
        repo,
        _as({Permissions.patientRead}),
      )(const StaffAssignment(accountId: 'autre', roleId: 'r', unitIds: {}));
      expect(result.swap().toOption().toNullable(), isA<PermissionFailure>());
      expect(repo.calls, 0);
    });

    test('ni son propre rôle, ni un rôle vide', () async {
      final repo = _Repo();
      final update = UpdateStaffAssignment(
        repo,
        _as({Permissions.usersManage}),
      );
      final self = await update(
        const StaffAssignment(accountId: 'moi', roleId: 'r', unitIds: {}),
      );
      final empty = await update(
        const StaffAssignment(accountId: 'autre', roleId: '', unitIds: {}),
      );
      expect(self.swap().toOption().toNullable(), isA<ValidationFailure>());
      expect(empty.swap().toOption().toNullable(), isA<ValidationFailure>());
      expect(repo.calls, 0);
    });

    test('un autre compte : transmis au repository', () async {
      final repo = _Repo();
      final result = await UpdateStaffAssignment(
        repo,
        _as({Permissions.usersManage}),
      )(const StaffAssignment(accountId: 'autre', roleId: 'r', unitIds: {'u'}));
      expect(result.isRight(), isTrue);
      expect(repo.calls, 1);
    });
  });
}
