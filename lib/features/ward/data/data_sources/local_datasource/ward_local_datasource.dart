import 'package:lopitalo/features/ward/data/data_sources/local_datasource/ward_fixtures.dart';
import 'package:lopitalo/features/ward/domain/entities/ward_plan.dart';

/// Base locale de la feature « Plan des lits ».
///
/// Pour l'instant, renvoie des données fictives ([WardFixtures]) : la base
/// locale et la synchronisation seront branchées plus tard.
class WardLocalDataSource {
  Future<WardPlan> readWardPlan() async => WardFixtures.data;
}
