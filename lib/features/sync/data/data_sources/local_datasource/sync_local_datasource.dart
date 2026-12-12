import 'package:lopitalo/features/sync/data/data_sources/local_datasource/sync_fixtures.dart';
import 'package:lopitalo/features/sync/domain/entities/sync_data.dart';

/// Base locale de la feature « Synchronisation ».
///
/// Pour l'instant, renvoie des données fictives ([SyncFixtures]) : la base
/// locale et la synchronisation seront branchées plus tard.
class SyncLocalDataSource {
  Future<SyncData> readSyncData() async => SyncFixtures.data;
}
