import 'package:lopitalo/features/handover/data/data_sources/local_datasource/handover_fixtures.dart';
import 'package:lopitalo/features/handover/domain/entities/handover_data.dart';

/// Base locale de la feature « Transmissions ».
///
/// Pour l'instant, renvoie des données fictives ([HandoverFixtures]) : la base
/// locale et la synchronisation seront branchées plus tard.
class HandoverLocalDataSource {
  Future<HandoverData> readHandoverData() async => HandoverFixtures.data;
}
