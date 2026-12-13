import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/access/permission_check.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/handover/domain/entities/handover_data.dart';
import 'package:lopitalo/features/handover/domain/repositories/handover_repository.dart';

/// Lit les tâches, les notes et la relève du service.
class GetHandoverData extends UseCase<HandoverData, NoParams> {
  GetHandoverData(this._repository, this._current);

  final HandoverRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, HandoverData>> call(NoParams params) async {
    final denied = _current.deniedUnless({Permissions.patientRead});
    if (denied != null) return Left(denied);
    return _repository.getHandoverData();
  }
}

/// Nouvelle transmission : une note, ou une tâche à heure fixe.
class NewHandover extends Equatable {
  const NewHandover.note(this.text) : dueAt = null, forMe = false;

  const NewHandover.task(this.text, DateTime this.dueAt, {this.forMe = false});

  final String text;

  /// `null` pour une note.
  final DateTime? dueAt;
  final bool forMe;

  bool get isTask => dueAt != null;

  @override
  List<Object?> get props => [text, dueAt, forMe];
}

class AddHandover extends UseCase<Unit, NewHandover> {
  AddHandover(this._repository, this._current);

  final HandoverRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, Unit>> call(NewHandover entry) async {
    final denied = _current.deniedUnless({
      entry.isTask ? Permissions.careWrite : Permissions.notesWrite,
    });
    if (denied != null) return Left(denied);
    final text = entry.text.trim();
    if (text.isEmpty) {
      return const Left(ValidationFailure('Écrivez la transmission.'));
    }
    if (!entry.isTask) return _repository.addNote(text);
    return _repository.addTask(text, entry.dueAt!, forMe: entry.forMe);
  }
}

/// Coche une tâche faite (ou la décoche).
class SetTaskDone extends UseCase<Unit, (String, bool)> {
  SetTaskDone(this._repository, this._current);

  final HandoverRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, Unit>> call((String, bool) params) async {
    final denied = _current.deniedUnless({Permissions.careWrite});
    if (denied != null) return Left(denied);
    return _repository.setTaskDone(params.$1, params.$2);
  }
}

/// Ouvre le dossier du patient d'une tâche.
class OpenTaskPatient extends UseCase<Unit, CareTask> {
  OpenTaskPatient(this._repository, this._current);

  final HandoverRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, Unit>> call(CareTask task) async {
    final denied = _current.deniedUnless({Permissions.patientRead});
    if (denied != null) return Left(denied);
    return _repository.openTask(task);
  }
}
