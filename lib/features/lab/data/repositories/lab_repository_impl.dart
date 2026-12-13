import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/lab/data/data_sources/local_datasource/lab_local_datasource.dart';
import 'package:lopitalo/features/lab/domain/entities/lab_data.dart';
import 'package:lopitalo/features/lab/domain/repositories/lab_repository.dart';

/// Lit et écrit dans la base locale ; la synchronisation se fait à part.
class LabRepositoryImpl implements LabRepository {
  LabRepositoryImpl(this._local);

  final LabLocalDataSource _local;

  @override
  Future<Either<Failure, LabData>> getLabData(String? requestId) =>
      _guard(() => _local.readData(requestId));

  @override
  Future<Either<Failure, Unit>> requestExams(
    List<String> examTypeIds, {
    required bool urgent,
    List<String> examNames = const [],
  }) => _run(
    () => _local.requestExams(examTypeIds, urgent, examNames: examNames),
  );

  @override
  Future<Either<Failure, Unit>> receive(String requestId) =>
      _run(() => _local.receive(requestId));

  @override
  Future<Either<Failure, Unit>> recordResult(
    String requestId,
    Map<String, LabValue> values,
    String comment,
  ) => _run(() => _local.recordResult(requestId, values, comment));

  static Future<Either<Failure, Unit>> _run(Future<void> Function() run) =>
      _guard(() async {
        await run();
        return unit;
      });

  static Future<Either<Failure, T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Right(await run());
    } on LabActionException catch (e) {
      return Left(ValidationFailure(e.message));
    } catch (_) {
      return const Left(StorageFailure());
    }
  }
}
