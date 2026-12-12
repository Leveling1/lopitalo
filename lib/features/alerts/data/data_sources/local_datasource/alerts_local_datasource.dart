import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/alerts_fixtures.dart';
import 'package:lopitalo/features/alerts/domain/entities/alerts_data.dart';

/// Base locale de la feature « Alertes ».
///
/// Pour l'instant, renvoie des données fictives ([AlertsFixtures]) : la base
/// locale et la synchronisation seront branchées plus tard.
class AlertsLocalDataSource {
  Future<AlertsData> readAlertsData() async => AlertsFixtures.data;
}
