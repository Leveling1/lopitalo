import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/organization/bed_labels.dart';
import 'package:equatable/equatable.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/access/permission_check.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/ward/domain/entities/ward_plan.dart';
import 'package:lopitalo/features/ward/domain/repositories/ward_repository.dart';

/// Lit le plan des lits du service.
class GetWardPlan extends UseCase<WardPlan, NoParams> {
  GetWardPlan(this._repository, this._current);

  final WardRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, WardPlan>> call(NoParams params) async {
    final denied = _current.deniedUnless({Permissions.patientRead});
    if (denied != null) return Left(denied);
    return _repository.getWardPlan();
  }
}

/// Choisit un lit du plan.
class SelectWardBed extends UseCase<Unit, WardBed> {
  SelectWardBed(this._repository, this._current);

  final WardRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, Unit>> call(WardBed bed) async {
    final denied = _current.deniedUnless({Permissions.patientRead});
    if (denied != null) return Left(denied);
    return _repository.selectBed(bed);
  }
}

/// « Marquer vu » depuis le plan.
class MarkBedSeen extends UseCase<Unit, String> {
  MarkBedSeen(this._repository, this._current);

  final WardRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, Unit>> call(String admissionId) async {
    final denied = _current.deniedUnless({
      Permissions.vitalsWrite,
      Permissions.careWrite,
    });
    if (denied != null) return Left(denied);
    return _repository.markSeen(admissionId);
  }
}

class ChangeBedParams extends Equatable {
  const ChangeBedParams(this.bed, this.reason);

  final WardBed bed;
  final String reason;

  @override
  List<Object?> get props => [bed, reason];
}

/// Transfère le patient du dossier ouvert vers un lit libre.
class ChangeBed extends UseCase<Unit, ChangeBedParams> {
  ChangeBed(this._repository, this._current);

  final WardRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, Unit>> call(ChangeBedParams params) async {
    final denied = _current.deniedUnless({Permissions.patientAdmit});
    if (denied != null) return Left(denied);
    if (params.bed.state != BedState.free) {
      return const Left(ValidationFailure("Ce lit n'est pas libre."));
    }
    return _repository.changeBed(params.bed.bedId, params.reason);
  }
}

/// Lit indisponible (nettoyage, panne), ou remis en service.
class SetBedAvailable extends UseCase<Unit, WardBed> {
  SetBedAvailable(this._repository, this._current);

  final WardRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, Unit>> call(WardBed bed) async {
    final denied = _current.deniedUnless({
      Permissions.patientAdmit,
      Permissions.organizationManage,
    });
    if (denied != null) return Left(denied);
    if (bed.state == BedState.occupied) {
      return const Left(ValidationFailure('Ce lit est occupé.'));
    }
    return _repository.setBedAvailable(
      bed.bedId,
      bed.state == BedState.unavailable,
    );
  }
}

class NewRoom extends Equatable {
  const NewRoom(this.name, this.beds);

  NewRoom.series(this.name, String prefix, int count)
    : beds = BedLabels.series(prefix, count);

  final String name;
  final List<String> beds;

  @override
  List<Object?> get props => [name, beds];
}

/// Ajoute une salle au service affiché.
class AddWardRoom extends UseCase<Unit, NewRoom> {
  AddWardRoom(this._repository, this._current);

  final WardRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, Unit>> call(NewRoom room) async {
    final denied = _current.deniedUnless({Permissions.organizationManage});
    if (denied != null) return Left(denied);
    if (room.name.trim().isEmpty) {
      return const Left(ValidationFailure('Indiquez le nom de la salle.'));
    }
    if (room.beds.isEmpty) {
      return const Left(ValidationFailure('Une salle a au moins un lit.'));
    }
    return _repository.addRoom(room.name.trim(), room.beds);
  }
}

/// Ouvre le plan des lits du service choisi.
class SelectWardService extends UseCase<Unit, String> {
  SelectWardService(this._repository, this._current);
  final WardRepository _repository;
  final CurrentAccountHolder _current;
  @override
  Future<Either<Failure, Unit>> call(String unitId) async {
    final denied = _current.deniedUnless({Permissions.patientRead});
    if (denied != null) return Left(denied);
    return _repository.selectService(unitId);
  }
}
