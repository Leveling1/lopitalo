import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import '../../domain/repositories/lab_result_notifications_repository.dart';
import '../data_sources/local_datasource/lab_result_notifications_local_datasource.dart';

class LabResultNotificationsRepositoryImpl
    implements LabResultNotificationsRepository {
  LabResultNotificationsRepositoryImpl(this._local);
  final LabResultNotificationsLocalDataSource _local;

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
