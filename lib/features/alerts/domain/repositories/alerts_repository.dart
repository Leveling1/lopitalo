import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/alerts/domain/entities/alerts_data.dart';

/// Accès aux données de la feature « Alertes ».
abstract class AlertsRepository {
  /// Lit les données depuis la base locale (hors ligne d'abord).
  Future<Either<Failure, AlertsData>> getAlertsData();
}
