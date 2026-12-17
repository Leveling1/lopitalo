import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import '../data_sources/local_datasource/settings_local_datasource.dart';
import '../../domain/entities/settings_data.dart';
import '../../domain/repositories/settings_repository.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl(this._local);
  final SettingsLocalDataSource _local;
  Future<Either<Failure, T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Right(await run());
    } on SettingsActionException catch (e) {
      return Left(ValidationFailure(e.message));
    } catch (_) {
      return const Left(StorageFailure());
    }
  }

  Future<Either<Failure, Unit>> _write(Future<void> Function() run) =>
      _guard(() async {
        await run();
        return unit;
      });
  @override
  Future<Either<Failure, Unit>> saveService(SettingsService service) =>
      _write(() => _local.saveService(service));

  @override
  Future<Either<Failure, Unit>> saveServiceField(
    SettingsServiceFieldEdit edit,
  ) => _write(() => _local.saveServiceField(edit));

  @override
  Future<Either<Failure, SettingsData>> getSettingsData() =>
      _guard(_local.readSettingsData);
  @override
  Future<Either<Failure, Unit>> savePriority(AlarmLevel level) =>
      _write(() => _local.savePriority(level));
  @override
  Future<Either<Failure, Unit>> savePriorities(List<AlarmLevel> levels) =>
      _write(() => _local.savePriorities(levels));

  @override
  Future<Either<Failure, Unit>> saveRole(SettingsRole role) =>
      _write(() => _local.saveRole(role));
  @override
  Future<Either<Failure, Unit>> setTextSize(int size) =>
      _write(() => _local.setTextSize(size));
  @override
  Future<Either<Failure, Unit>> saveShiftHours(int day, int night) =>
      _write(() => _local.saveShiftHours(day, night));
}
