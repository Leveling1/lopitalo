import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';
import 'package:lopitalo/features/users/domain/repositories/users_repository.dart';

/// Vérifie que le compte connecté peut gérer le personnel.
Failure? _denied(CurrentAccountHolder current) {
  final account = current.valueOrNull;
  if (account == null) {
    return const PermissionFailure("Personne n'est connecté.");
  }
  if (!account.can(Permissions.usersManage)) return const PermissionFailure();
  return null;
}

/// Lit le personnel. Paramètre : membre affiché (ou `null`).
class GetStaffData extends UseCase<StaffData, String?> {
  GetStaffData(this._repository, this._current);

  final UsersRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, StaffData>> call(String? selectedId) async {
    final denied = _denied(_current);
    if (denied != null) return Left(denied);
    return _repository.getStaffData(selectedId);
  }
}

/// Crée un compte du personnel. Le chef d'établissement crée les comptes :
/// personne ne s'inscrit seul (docs/securite.md §4.2).
class CreateStaffAccount extends UseCase<IssuedCode, NewStaff> {
  CreateStaffAccount(this._repository, this._current);

  final UsersRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, IssuedCode>> call(NewStaff staff) async {
    final denied = _denied(_current);
    if (denied != null) return Left(denied);
    if (staff.lastName.trim().isEmpty || staff.firstName.trim().isEmpty) {
      return const Left(ValidationFailure('Indiquez le nom et le prénom.'));
    }
    if (staff.roleId.isEmpty) {
      return const Left(ValidationFailure('Choisissez un rôle.'));
    }
    return _repository.createAccount(staff);
  }
}

/// Nouveau code d'activation : le précédent ne marche plus. Sert aussi au
/// mot de passe oublié (le compte repasse « à activer »).
class IssueActivationCode extends UseCase<IssuedCode, String> {
  IssueActivationCode(this._repository, this._current);

  final UsersRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, IssuedCode>> call(String accountId) async {
    final denied = _denied(_current);
    if (denied != null) return Left(denied);
    if (accountId == _current.value.accountId) {
      return const Left(
        ValidationFailure(
          'Vous ne pouvez pas réinitialiser votre propre compte.',
        ),
      );
    }
    return _repository.issueCode(accountId);
  }
}

class SuspensionParams {
  const SuspensionParams(this.accountId, {required this.suspended});

  final String accountId;
  final bool suspended;
}

/// Suspend ou réactive un compte. On ne se suspend pas soi-même.
class SetAccountSuspended extends UseCase<Unit, SuspensionParams> {
  SetAccountSuspended(this._repository, this._current);

  final UsersRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, Unit>> call(SuspensionParams params) async {
    final denied = _denied(_current);
    if (denied != null) return Left(denied);
    if (params.accountId == _current.value.accountId) {
      return const Left(
        ValidationFailure('Vous ne pouvez pas suspendre votre propre compte.'),
      );
    }
    return _repository.setSuspended(params.accountId, params.suspended);
  }
}

/// Change le rôle et les services d'un compte. On ne modifie pas son propre
/// rôle : on pourrait perdre la gestion du personnel.
class UpdateStaffAssignment extends UseCase<Unit, StaffAssignment> {
  UpdateStaffAssignment(this._repository, this._current);

  final UsersRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, Unit>> call(StaffAssignment assignment) async {
    final denied = _denied(_current);
    if (denied != null) return Left(denied);
    if (assignment.accountId == _current.value.accountId) {
      return const Left(
        ValidationFailure('Vous ne pouvez pas modifier votre propre rôle.'),
      );
    }
    if (assignment.roleId.isEmpty) {
      return const Left(ValidationFailure('Choisissez un rôle.'));
    }
    return _repository.updateAssignment(assignment);
  }
}

/// Réessaie la publication du même code sans recréer le compte.
class PublishStaffInvitation extends UseCase<IssuedCode, IssuedCode> {
  PublishStaffInvitation(this.repository, this.current);
  final UsersRepository repository;
  final CurrentAccountHolder current;
  @override
  Future<Either<Failure, IssuedCode>> call(IssuedCode params) async {
    final denied = _denied(current);
    if (denied != null) return Left(denied);
    return repository.publishInvitation(params);
  }
}
