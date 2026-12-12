import 'package:lopitalo/features/lab/data/data_sources/local_datasource/lab_fixtures.dart';
import 'package:lopitalo/features/lab/domain/entities/lab_data.dart';

/// Base locale de la feature « Laboratoire ».
///
/// Pour l'instant, renvoie des données fictives ([LabFixtures]) : la base
/// locale et la synchronisation seront branchées plus tard.
class LabLocalDataSource {
  Future<LabData> readLabData() async => LabFixtures.data;
}
