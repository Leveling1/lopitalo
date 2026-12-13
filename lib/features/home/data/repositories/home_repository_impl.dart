import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/home/data/data_sources/local_datasource/home_local_datasource.dart';
import 'package:lopitalo/features/home/domain/entities/home_overview.dart';
import 'package:lopitalo/features/home/domain/repositories/home_repository.dart';

/// Lit et écrit dans la base locale ; la synchronisation se fait à part.
class HomeRepositoryImpl implements HomeRepository {
  HomeRepositoryImpl(this._local);

  final HomeLocalDataSource _local;

  @override
  Future<Either<Failure, HomeOverview>> getHomeOverview() =>
      _guard(_local.readOverview);

  @override
  Future<Either<Failure, Unit>> openPatient(
    String patientId,
    String? admissionId,
  ) => _guard(() async {
    _local.openPatient(patientId, admissionId);
    return unit;
  });

  @override
  Future<Either<Failure, Unit>> completeTask(String taskId) => _guard(() async {
    await _local.completeTask(taskId);
    return unit;
  });

  @override
  Future<Either<Failure, Unit>> openExamRequest(String requestId) =>
      _guard(() async {
        await _local.openExamRequest(requestId);
        return unit;
      });

  static Future<Either<Failure, T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Right(await run());
    } catch (_) {
      return const Left(StorageFailure());
    }
  }
}
