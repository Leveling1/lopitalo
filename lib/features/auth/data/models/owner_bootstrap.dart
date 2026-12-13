import 'package:lopitalo/core/database/bootstrap_tables.dart';

/// Copie initiale des données métier, autorisée pour le propriétaire.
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

  /// Facultatives pour accepter les anciennes copies et celles du personnel.
  /// Ordre des dépendances pour l'installation locale transactionnelle.
  static const clinicalTableNames = [
    'patients',
    'visits',
    'admissions',
    'bed_assignments',
    'diagnoses',
    'medical_history',
    'allergies',
    'vital_readings',
    'vital_values',
    'care_plans',
    'clinical_notes',
    'custom_field_values',
    'exam_requests',
    'exam_request_events',
    'exam_results',
    'exam_result_values',
    'reminders',
    'record_access_logs',
  ];

  factory OwnerBootstrap.fromJson(Map<String, dynamic> json) {
    if (json['schema_version'] != 1) {
      throw const FormatException('Version de restauration incompatible.');
    }
    final tables = json['tables'] as Map<String, dynamic>;
    return OwnerBootstrap(
      establishmentId: json['establishment_id'] as String,
      accountId: json['account_id'] as String,
      tables: {
        for (final name in [...tableNames, ...clinicalTableNames])
          name: [
            for (final row in (tables[name] as List? ?? const []))
              Map<String, dynamic>.from(row as Map),
          ],
      },
    );
  }
}
