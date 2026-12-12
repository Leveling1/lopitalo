import 'package:lopitalo/features/patients/data/data_sources/local_datasource/patients_fixtures.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';

/// Base locale de la feature « Patients ».
///
/// Pour l'instant, renvoie des données fictives ([PatientsFixtures]) : la base
/// locale et la synchronisation seront branchées plus tard.
class PatientsLocalDataSource {
  Future<PatientsData> readPatientsData() async => PatientsFixtures.data;
}
