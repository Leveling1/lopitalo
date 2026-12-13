import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import '../../domain/repositories/unseen_notifications_repository.dart';
import '../data_sources/local_datasource/unseen_notifications_local_datasource.dart';

class UnseenNotificationsRepositoryImpl
    implements UnseenNotificationsRepository {
  UnseenNotificationsRepositoryImpl(this._local);
  final UnseenNotificationsLocalDataSource _local;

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
