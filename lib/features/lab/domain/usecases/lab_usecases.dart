import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/access/permission_check.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/lab/domain/entities/lab_data.dart';
import 'package:lopitalo/features/lab/domain/repositories/lab_repository.dart';

/// Lit la file du laboratoire et les examens du patient ouvert.
/// Paramètre : demande choisie dans la file (ou `null`).
class GetLabData extends UseCase<LabData, String?> {
  GetLabData(this._repository, this._current);

  final LabRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, LabData>> call(String? requestId) async {
    final denied = _current.deniedUnless({
      Permissions.labRead,
      Permissions.labResultWrite,
      Permissions.labRequest,
    });
    if (denied != null) return Left(denied);
    return _repository.getLabData(requestId);
  }
}

class ExamOrder extends Equatable {
  const ExamOrder(
    this.examTypeIds, {
    required this.urgent,
    this.examNames = const [],
  });

  final List<String> examNames;

  final List<String> examTypeIds;
  final bool urgent;

  @override
  List<Object?> get props => [examTypeIds, examNames, urgent];
}

/// Demande des examens pour le patient ouvert.
class RequestExams extends UseCase<Unit, ExamOrder> {
  RequestExams(this._repository, this._current);

  final LabRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, Unit>> call(ExamOrder order) async {
    final denied = _current.deniedUnless({Permissions.labRequest});
    if (denied != null) return Left(denied);
    final names = order.examNames
        .map((name) => name.trim())
        .where((name) => name.isNotEmpty)
        .toList();
    if (order.examTypeIds.isEmpty && names.isEmpty) {
      return const Left(ValidationFailure('Saisissez au moins un examen.'));
    }
    return _repository.requestExams(
      order.examTypeIds,
      urgent: order.urgent,
      examNames: names,
    );
  }
}

/// Échantillon reçu au laboratoire.
class ReceiveSample extends UseCase<Unit, String> {
  ReceiveSample(this._repository, this._current);

  final LabRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, Unit>> call(String requestId) async {
    final denied = _current.deniedUnless({Permissions.labResultWrite});
    if (denied != null) return Left(denied);
    return _repository.receive(requestId);
  }
}

/// Lecture d'un nombre tapé (`11,2`). `null` si illisible.
double? parseLabNumber(String text) =>
    double.tryParse(text.trim().replaceAll(',', '.'));

/// Interprète la saisie : une valeur hors norme passe tout de suite en
/// rouge, avec le mot et la plage normale.
class InterpretLabInput {
  const InterpretLabInput();

  ResultParam call(ResultParam param, String text) {
    final normal = param.normal.isEmpty ? '' : 'normale ${param.normal}';
    String capital(String s) =>
        s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';
    if (!param.numeric || text.trim().isEmpty) {
      return param.withValue(text, hint: capital(normal));
    }
    final value = parseLabNumber(text);
    if (value == null) {
      return param.withValue(text, hint: 'Nombre attendu', alert: true);
    }
    final flag = param.range.evaluate(value);
    if (flag == null || !flag.isAlert) {
      return param.withValue(text, hint: capital(normal));
    }
    final word = capital(flag.label());
    return param.withValue(
      text,
      hint: normal.isEmpty ? word : '$word · $normal',
      alert: flag.isAlert,
    );
  }
}

class LabResultInput extends Equatable {
  const LabResultInput(this.entry, this.comment);

  /// Demande saisie, avec les valeurs tapées dans `params[i].value`.
  final LabEntry entry;
  final String comment;

  @override
  List<Object?> get props => [entry, comment];
}

/// Valide une réponse libre ou les valeurs structurées des anciennes demandes.
class RecordLabResult extends UseCase<Unit, LabResultInput> {
  RecordLabResult(this._repository, this._current);

  final LabRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, Unit>> call(LabResultInput input) async {
    final denied = _current.deniedUnless({Permissions.labResultWrite});
    if (denied != null) return Left(denied);
    final values = <String, LabValue>{};
    for (final p in input.entry.params) {
      final text = p.value.trim();
      if (text.isEmpty) continue;
      if (!p.numeric) {
        values[p.id] = (number: null, text: text, flag: null);
        continue;
      }
      final number = parseLabNumber(text);
      if (number == null) {
        return Left(ValidationFailure('${p.name} : valeur illisible.'));
      }
      values[p.id] = (
        number: number,
        text: null,
        flag: p.range.evaluate(number),
      );
    }
    if (values.isEmpty && input.comment.trim().isEmpty) {
      return Left(
        ValidationFailure(
          input.entry.params.isEmpty
              ? 'Saisissez le résultat de l’examen.'
              : 'Saisissez au moins une valeur.',
        ),
      );
    }
    return _repository.recordResult(
      input.entry.requestId,
      values,
      input.comment.trim(),
    );
  }
}

/// Filtre le catalogue local sans modifier les examens choisis.
class SearchExamCatalog
    extends UseCase<List<CatalogExam>, (List<CatalogExam>, String)> {
  @override
  Future<Either<Failure, List<CatalogExam>>> call(
    (List<CatalogExam>, String) params,
  ) async {
    final query = params.$2.trim().toLowerCase();
    return Right([
      for (final exam in params.$1)
        if (exam.name.toLowerCase().contains(query)) exam,
    ]);
  }
}
