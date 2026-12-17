import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/access/permission_check.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import '../entities/settings_data.dart';
import '../repositories/settings_repository.dart';

class SavePriority extends UseCase<Unit, AlarmLevel> {
  SavePriority(this.repository, this.current);
  final SettingsRepository repository;
  final CurrentAccountHolder current;
  @override
  Future<Either<Failure, Unit>> call(AlarmLevel level) async {
    final denied = current.deniedUnless({Permissions.settingsManage});
    if (denied != null) return Left(denied);
    final invalid = validate(level);
    if (invalid != null) return Left(invalid);
    return repository.savePriority(level);
  }

  static Failure? validate(AlarmLevel level) {
    if (level.id.isEmpty ||
        level.label.trim().isEmpty ||
        (level.delayMinutes != null && level.delayMinutes! <= 0)) {
      return const ValidationFailure(
        'Indiquez un nom et un délai positif, ou aucun délai.',
      );
    }
    return null;
  }
}

class SaveSettingsRole extends UseCase<Unit, SettingsRole> {
  SaveSettingsRole(this.repository, this.current);
  final SettingsRepository repository;
  final CurrentAccountHolder current;
  @override
  Future<Either<Failure, Unit>> call(SettingsRole role) async {
    final denied = current.deniedUnless({Permissions.usersManage});
    if (denied != null) return Left(denied);
    final codes = {for (final p in Permissions.catalog) p.code};
    if (role.name.trim().isEmpty ||
        !codes.containsAll(role.permissions) ||
        !{
          RoleScopes.ownUnits,
          RoleScopes.selectedUnits,
          RoleScopes.establishment,
        }.contains(role.scope)) {
      return const Left(
        ValidationFailure('Vérifiez le nom et les permissions du rôle.'),
      );
    }
    return repository.saveRole(role);
  }
}

class SetSettingsTextSize extends UseCase<Unit, int> {
  SetSettingsTextSize(this.repository, this.current);
  final SettingsRepository repository;
  final CurrentAccountHolder current;
  @override
  Future<Either<Failure, Unit>> call(int size) async {
    if (current.valueOrNull == null) return const Left(PermissionFailure());
    if (size < 0 || size >= SettingsData.textSizes.length) {
      return const Left(ValidationFailure('Taille du texte inconnue.'));
    }
    return repository.setTextSize(size);
  }
}

class SaveShiftHours extends UseCase<Unit, (int, int)> {
  SaveShiftHours(this.repository, this.current);
  final SettingsRepository repository;
  final CurrentAccountHolder current;
  @override
  Future<Either<Failure, Unit>> call((int, int) hours) async {
    final denied = current.deniedUnless({Permissions.settingsManage});
    if (denied != null) return Left(denied);
    if (hours.$1 < 0 ||
        hours.$1 > 23 ||
        hours.$2 < 0 ||
        hours.$2 > 23 ||
        hours.$1 == hours.$2) {
      return const Left(
        ValidationFailure('Choisissez deux heures distinctes entre 0 et 23 h.'),
      );
    }
    return repository.saveShiftHours(hours.$1, hours.$2);
  }
}

/// Valide tous les brouillons avant une écriture atomique.
class SavePriorities extends UseCase<Unit, List<AlarmLevel>> {
  SavePriorities(this.repository, this.current);
  final SettingsRepository repository;
  final CurrentAccountHolder current;
  @override
  Future<Either<Failure, Unit>> call(List<AlarmLevel> levels) async {
    final denied = current.deniedUnless({Permissions.settingsManage});
    if (denied != null) return Left(denied);
    for (final level in levels) {
      final invalid = SavePriority.validate(level);
      if (invalid != null) return Left(invalid);
    }
    return repository.savePriorities(levels);
  }
}

class SaveSettingsService extends UseCase<Unit, SettingsServiceEdit> {
  SaveSettingsService(this.repository, this.current);
  final SettingsRepository repository;
  final CurrentAccountHolder current;
  @override
  Future<Either<Failure, Unit>> call(SettingsServiceEdit edit) async {
    final denied = current.deniedUnless({Permissions.organizationManage});
    if (denied != null) return Left(denied);
    return switch (edit) {
      SettingsService() => _saveService(edit),
      SettingsServiceFieldEdit() => _saveField(edit),
    };
  }

  Future<Either<Failure, Unit>> _saveService(SettingsService service) async {
    if (service.name.trim().isEmpty ||
        !{'care', 'technical'}.contains(service.kind)) {
      return const Left(
        ValidationFailure('Indiquez un nom et un type de service valide.'),
      );
    }
    return repository.saveService(service);
  }

  Future<Either<Failure, Unit>> _saveField(
    SettingsServiceFieldEdit edit,
  ) async {
    final denied = current.deniedUnless({Permissions.settingsManage});
    if (denied != null) return Left(denied);
    final field = edit.field;
    if (edit.serviceId.isEmpty ||
        field.label.trim().isEmpty ||
        field.decimals < 0 ||
        field.decimals > 2 ||
        (field.code.isEmpty && !field.enabled)) {
      return const Left(ValidationFailure('Indiquez un nom de champ valide.'));
    }
    return repository.saveServiceField(edit);
  }
}
