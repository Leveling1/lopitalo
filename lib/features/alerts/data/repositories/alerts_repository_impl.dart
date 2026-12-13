import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/alerts_local_datasource.dart';
import 'package:lopitalo/features/alerts/domain/entities/alerts_data.dart';
import 'package:lopitalo/features/alerts/domain/repositories/alerts_repository.dart';

/// Lit et écrit dans la base locale ; la synchronisation se fait à part.
class AlertsRepositoryImpl implements AlertsRepository {
  AlertsRepositoryImpl(this._local);

  final AlertsLocalDataSource _local;

  @override
  Future<Either<Failure, AlertsData>> getAlertsData(
    String? selectedId, {
    bool hospital = false,
  }) => _guard(() => _local.readData(selectedId, hospital));

  @override
  Future<Either<Failure, Unit>> markSeen(AlertItem alert) =>
      _run(() => _local.markSeen(alert));

  @override
  Future<Either<Failure, Unit>> open(AlertItem alert) =>
      _run(() => _local.open(alert));

  @override
  Future<Either<Failure, Unit>> receiveExam(ExamReminder reminder) =>
      _run(() => _local.receiveExam(reminder));

  @override
  Future<Either<Failure, Unit>> snooze(String alertId, int minutes) =>
      _run(() => _local.snooze(alertId, minutes));

  @override
  Future<Either<Failure, Unit>> createReminder({
    String? admissionId,
    required String text,
    required DateTime dueAt,
    required int? repeatMin,
    required ReminderRecipient recipient,
  }) => _run(
    () => _local.createReminder(
      admissionId: admissionId,
      text: text,
      dueAt: dueAt,
      repeatMin: repeatMin,
      recipient: recipient,
    ),
  );

  @override
  Future<Either<Failure, Unit>> setRule(String ruleId, bool enabled) =>
      _run(() => _local.setRule(ruleId, enabled));

  @override
  Future<Either<Failure, Unit>> setDeviceSetting(String key, bool enabled) =>
      _run(() => _local.setDeviceSetting(key, enabled));

  static Future<Either<Failure, Unit>> _run(Future<void> Function() run) =>
      _guard(() async {
        await run();
        return unit;
      });

  static Future<Either<Failure, T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Right(await run());
    } on AlertActionException catch (e) {
      return Left(ValidationFailure(e.message));
    } catch (_) {
      return const Left(StorageFailure());
    }
  }
}
