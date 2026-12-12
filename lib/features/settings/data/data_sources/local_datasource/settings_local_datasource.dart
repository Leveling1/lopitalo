import 'package:lopitalo/features/settings/data/data_sources/local_datasource/settings_fixtures.dart';
import 'package:lopitalo/features/settings/domain/entities/settings_data.dart';

/// Base locale de la feature « Paramètres ».
///
/// Pour l'instant, renvoie des données fictives ([SettingsFixtures]) : la base
/// locale et la synchronisation seront branchées plus tard.
class SettingsLocalDataSource {
  Future<SettingsData> readSettingsData() async => SettingsFixtures.data;
}
