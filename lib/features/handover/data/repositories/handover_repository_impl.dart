import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/handover/data/data_sources/local_datasource/handover_local_datasource.dart';
import 'package:lopitalo/features/handover/domain/entities/handover_data.dart';
import 'package:lopitalo/features/handover/domain/repositories/handover_repository.dart';

/// Lit et écrit dans la base locale ; la synchronisation se fait à part.
class HandoverRepositoryImpl implements HandoverRepository {
  HandoverRepositoryImpl(this._local);

  final HandoverLocalDataSource _local;

  @override
  Future<Either<Failure, HandoverData>> getHandoverData() =>
      _guard(_local.readData);

  @override
  Future<Either<Failure, Unit>> addNote(String text) =>
      _run(() => _local.addNote(text));

  @override
  Future<Either<Failure, Unit>> addTask(
    String text,
    DateTime dueAt, {
    required bool forMe,
  }) => _run(() => _local.addTask(text, dueAt, forMe));

  @override
  Future<Either<Failure, Unit>> setTaskDone(String taskId, bool done) =>
      _run(() => _local.setTaskDone(taskId, done));

  @override
  Future<Either<Failure, Unit>> openTask(CareTask task) =>
      _run(() async => _local.openTask(task));

  static Future<Either<Failure, Unit>> _run(Future<void> Function() run) =>
      _guard(() async {
        await run();
        return unit;
      });

  static Future<Either<Failure, T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Right(await run());
    } on HandoverActionException catch (e) {
      return Left(ValidationFailure(e.message));
    } catch (_) {
      return const Left(StorageFailure());
    }
  }
}
