import 'package:lopitalo/features/home/data/data_sources/local_datasource/home_fixtures.dart';
import 'package:lopitalo/features/home/domain/entities/home_overview.dart';

/// Base locale de la feature « Accueil ».
///
/// Pour l'instant, renvoie des données fictives ([HomeFixtures]) : la base
/// locale et la synchronisation seront branchées plus tard.
class HomeLocalDataSource {
  Future<HomeOverview> readHomeOverview() async => HomeFixtures.data;
}
