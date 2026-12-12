import 'package:lopitalo/features/audit/data/data_sources/local_datasource/audit_fixtures.dart';
import 'package:lopitalo/features/audit/domain/entities/audit_data.dart';

/// Base locale de la feature « Historique ».
///
/// Pour l'instant, renvoie des données fictives ([AuditFixtures]) : la base
/// locale et la synchronisation seront branchées plus tard.
class AuditLocalDataSource {
  Future<AuditData> readAuditData() async => AuditFixtures.data;
}
