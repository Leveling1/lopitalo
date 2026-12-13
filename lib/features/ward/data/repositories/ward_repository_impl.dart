import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/ward/data/data_sources/local_datasource/ward_local_datasource.dart';
import 'package:lopitalo/features/ward/domain/entities/ward_plan.dart';
import 'package:lopitalo/features/ward/domain/repositories/ward_repository.dart';

/// Lit et écrit dans la base locale ; la synchronisation se fait à part.
class WardRepositoryImpl implements WardRepository {
  WardRepositoryImpl(this._local);

  final WardLocalDataSource _local;

  @override
  Future<Either<Failure, WardPlan>> getWardPlan() => _guard(_local.readPlan);

  @override
  Future<Either<Failure, Unit>> selectBed(WardBed bed) =>
      _run(() => _local.selectBed(bed));

  @override
  Future<Either<Failure, Unit>> markSeen(String admissionId) =>
      _run(() => _local.markSeen(admissionId));

  @override
  Future<Either<Failure, Unit>> changeBed(String bedId, String reason) =>
      _run(() => _local.changeBed(bedId, reason));

  @override
  Future<Either<Failure, Unit>> setBedAvailable(String bedId, bool available) =>
      _run(() => _local.setBedAvailable(bedId, available));

  @override
  Future<Either<Failure, Unit>> addRoom(String name, List<String> beds) =>
      _run(() => _local.addRoom(name, beds));

  @override
  Future<Either<Failure, Unit>> updateRoom(
    String roomId,
    String name,
    String prefix,
    List<String> beds,
  ) => _run(() => _local.updateRoom(roomId, name, prefix, beds));

  @override
  Future<Either<Failure, Unit>> deleteRoom(String roomId) =>
      _run(() => _local.deleteRoom(roomId));

  @override
  Future<Either<Failure, Unit>> selectService(String unitId) =>
      _run(() => _local.selectService(unitId));

  static Future<Either<Failure, Unit>> _run(Future<void> Function() run) =>
      _guard(() async {
        await run();
        return unit;
      });

  static Future<Either<Failure, T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Right(await run());
    } on WardActionException catch (e) {
      return Left(ValidationFailure(e.message));
    } catch (_) {
      return const Left(StorageFailure());
    }
  }
}
