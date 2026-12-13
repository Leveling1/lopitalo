import 'package:lopitalo/core/database/bootstrap_tables.dart';

/// Copie initiale de l'organisation, autorisée par le serveur pour son propriétaire.
class OwnerBootstrap {
  const OwnerBootstrap({
    required this.establishmentId,
    required this.accountId,
    required this.tables,
  });

  final String establishmentId;
  final String accountId;
  final Map<String, List<Map<String, dynamic>>> tables;

  static const tableNames = BootstrapTables.names;

  factory OwnerBootstrap.fromJson(Map<String, dynamic> json) {
    if (json['schema_version'] != 1) {
      throw const FormatException('Version de restauration incompatible.');
    }
    final tables = json['tables'] as Map<String, dynamic>;
    return OwnerBootstrap(
      establishmentId: json['establishment_id'] as String,
      accountId: json['account_id'] as String,
      tables: {
        for (final name in tableNames)
          name: [
            for (final row in tables[name] as List)
              Map<String, dynamic>.from(row as Map),
          ],
      },
    );
  }
}
