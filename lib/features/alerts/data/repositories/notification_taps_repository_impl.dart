import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import '../../domain/entities/notification_target.dart';
import '../../domain/repositories/notification_taps_repository.dart';
import '../data_sources/local_datasource/notification_taps_local_datasource.dart';

class NotificationTapsRepositoryImpl implements NotificationTapsRepository {
  NotificationTapsRepositoryImpl(this._local);
  final NotificationTapsLocalDataSource _local;

  @override
  Stream<NotificationTarget> watch() => _local.watch();

  @override
  Future<Either<Failure, bool>> open(NotificationTarget target) async {
    try {
      return Right(await _local.open(target));
    } catch (_) {
      return const Left(StorageFailure());
    }
  }
}
