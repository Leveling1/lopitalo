import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/access/permission_check.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/home/domain/entities/home_overview.dart';
import 'package:lopitalo/features/home/domain/repositories/home_repository.dart';

/// Lit l'accueil : service, laboratoire ou direction.
class GetHomeOverview extends UseCase<HomeOverview, NoParams> {
  GetHomeOverview(this._repository, this._current);

  final HomeRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, HomeOverview>> call(NoParams params) async {
    final denied = _current.deniedUnless({
      Permissions.patientRead,
      Permissions.labRead,
    });
    if (denied != null) return Left(denied);
    return _repository.getHomeOverview();
  }
}

/// Ouvre le dossier d'un patient depuis l'accueil.
class OpenHomePatient extends UseCase<Unit, (String, String?)> {
  OpenHomePatient(this._repository, this._current);

  final HomeRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, Unit>> call((String, String?) params) async {
    final denied = _current.deniedUnless({Permissions.patientRead});
    if (denied != null) return Left(denied);
    return _repository.openPatient(params.$1, params.$2);
  }
}

/// Coche une tâche depuis l'accueil.
class CompleteHomeTask extends UseCase<Unit, String> {
  CompleteHomeTask(this._repository, this._current);

  final HomeRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, Unit>> call(String taskId) async {
    final denied = _current.deniedUnless({Permissions.careWrite});
    if (denied != null) return Left(denied);
    return _repository.completeTask(taskId);
  }
}

/// Prépare la saisie directe d'un examen depuis l'accueil du laboratoire.
class OpenHomeExam extends UseCase<Unit, String> {
  OpenHomeExam(this._repository, this._current);
  final HomeRepository _repository;
  final CurrentAccountHolder _current;
  @override
  Future<Either<Failure, Unit>> call(String requestId) async {
    final denied = _current.deniedUnless({Permissions.labResultWrite});
    if (denied != null) return Left(denied);
    return _repository.openExamRequest(requestId);
  }
}
