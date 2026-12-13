import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import '../../domain/repositories/discharge_notifications_repository.dart';
import '../data_sources/local_datasource/discharge_notifications_local_datasource.dart';

class DischargeNotificationsRepositoryImpl
    implements DischargeNotificationsRepository {
  DischargeNotificationsRepositoryImpl(this._local);
  final DischargeNotificationsLocalDataSource _local;

  @override
  Future<Either<Failure, Unit>> reconcile() async {
    try {
      await _local.reconcile();
      return const Right(unit);
    } catch (_) {
      return const Left(StorageFailure());
    }
  }
}
