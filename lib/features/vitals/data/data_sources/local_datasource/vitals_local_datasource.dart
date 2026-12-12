import 'package:lopitalo/features/vitals/data/data_sources/local_datasource/vitals_fixtures.dart';
import 'package:lopitalo/features/vitals/domain/entities/vitals_data.dart';

/// Base locale de la feature « Signes vitaux ».
///
/// Pour l'instant, renvoie des données fictives ([VitalsFixtures]) : la base
/// locale et la synchronisation seront branchées plus tard.
class VitalsLocalDataSource {
  Future<VitalsData> readVitalsData() async => VitalsFixtures.data;
}
