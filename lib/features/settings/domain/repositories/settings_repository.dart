import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import '../entities/settings_data.dart';

abstract class SettingsRepository {
  Future<Either<Failure, SettingsData>> getSettingsData();
  Future<Either<Failure, Unit>> saveService(SettingsService service);
  Future<Either<Failure, Unit>> saveServiceField(SettingsServiceFieldEdit edit);
  Future<Either<Failure, Unit>> savePriority(AlarmLevel level);
  Future<Either<Failure, Unit>> savePriorities(List<AlarmLevel> levels);
  Future<Either<Failure, Unit>> saveRole(SettingsRole role);
  Future<Either<Failure, Unit>> setTextSize(int size);
  Future<Either<Failure, Unit>> saveShiftHours(int day, int night);
}
