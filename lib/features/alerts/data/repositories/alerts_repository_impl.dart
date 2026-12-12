import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/alerts_local_datasource.dart';
import 'package:lopitalo/features/alerts/domain/entities/alerts_data.dart';
import 'package:lopitalo/features/alerts/domain/repositories/alerts_repository.dart';

/// Lit et écrit dans la base locale ; la synchronisation se fait à part.
class AlertsRepositoryImpl implements AlertsRepository {
  AlertsRepositoryImpl(this._local);

  final AlertsLocalDataSource _local;

  @override
  Future<Either<Failure, AlertsData>> getAlertsData() async {
    try {
      return Right(await _local.readAlertsData());
    } catch (_) {
      return Left(CasheFailure());
    }
  }
}
