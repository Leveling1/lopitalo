import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/alerts/domain/entities/alerts_data.dart';
import 'package:lopitalo/features/alerts/domain/repositories/alerts_repository.dart';

/// Lit les données affichées par la feature « Alertes ».
class GetAlertsData extends UseCase<AlertsData, NoParams> {
  GetAlertsData(this._repository);

  final AlertsRepository _repository;

  @override
  Future<Either<Failure, AlertsData>> call(NoParams params) =>
      _repository.getAlertsData();
}
