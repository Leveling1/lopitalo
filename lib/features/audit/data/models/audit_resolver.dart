import 'package:lopitalo/core/extensions/device_platform.dart';
import 'package:drift/drift.dart';
import 'package:lopitalo/core/clinical/clinical_format.dart';

import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/database/app_database.dart';

/// Index chargé une fois par lecture : pas de requête par événement.
class AuditResolver {
  AuditResolver(this.rows, this.current);
  final Map<String, Map<String, Map<String, Object?>>> rows;
  final CurrentAccount current;

  Map<String, Object?> row(String table, Object? id) => rows[table]?[id] ?? {};
  String name(String table, Object? id) {
    final r = row(table, id);
    if (table == 'devices') {
      return (r['label'] as String?) ??
          devicePlatformName(r['platform'] as String?);
    }
    if (r.isEmpty) return id?.toString() ?? 'Système';
    if (table == 'patients' || table == 'accounts') {
      return '${r['last_name'] ?? ''} ${r['first_name'] ?? ''}'.trim();
    }
    return (r['label'] ?? r['name'] ?? id).toString();
  }

  static const parents = {
    'reading_id': 'vital_readings',
    'request_id': 'exam_requests',
    'result_id': 'exam_results',
    'admission_id': 'admissions',
    'visit_id': 'visits',
    'bed_id': 'beds',
    'room_id': 'rooms',
  };

  /// Retrouve les liens même pour les opérations qui ne changent qu'un champ.
  Map<String, Object?> links(
    String table,
    String id,
    Map<String, Object?> changes, [
    int depth = 0,
  ]) {
    final result = {...row(table, id), ...changes};
    if (table == 'patients') result['patient_id'] = id;
    if (table == 'admissions') result['admission_id'] = id;
    if (depth > 5) return result;
    for (final entry in parents.entries) {
      final parentId = result[entry.key];
      if (parentId is! String || (entry.value == table && parentId == id)) {
        continue;
      }
      final parent = links(entry.value, parentId, {}, depth + 1);
      for (final key in ['patient_id', 'admission_id', 'unit_id']) {
        if (parent[key] != null && result[key] == null) {
          result[key] = parent[key];
        }
      }
    }
    return result;
  }

  bool visible(Map<String, Object?> links) {
    if (current.wholeEstablishment) return true;
    final unit = links['unit_id'] as String?;
    if (unit != null) return current.covers(unit);
    final patient = links['patient_id'];
    if (patient == null) return false;
    return (rows['admissions'] ?? {}).values.any(
      (a) =>
          a['patient_id'] == patient && current.covers(a['unit_id'] as String?),
    );
  }

  String value(String field, Object? value) {
    if (value == null) return '—';
    final table = switch (field) {
      'priority_level_id' => 'priority_levels',
      'bed_id' => 'beds',
      'unit_id' => 'units',
      'role_id' => 'roles',
      'status_id' => 'admission_statuses',
      _ => null,
    };
    if (table != null) return name(table, value);
    if (field.endsWith('_at') && value is String) {
      final date = DateTime.tryParse(value);
      if (date != null) return ClinicalFormat.dateTime(date);
    }
    const labels = {
      'active': 'Actif',
      'pending': 'À activer',
      'disabled': 'Suspendu',
      'requested': 'Demandé',
      'received': 'Reçu',
      'sampled': 'Prélèvement effectué',
      'result_entered': 'Résultat saisi',
      'cancelled': 'Annulé',
    };
    return labels[value] ?? value.toString();
  }

  static Future<AuditResolver> load(
    AppDatabase db,
    CurrentAccount account,
  ) async {
    final index = <String, Map<String, Map<String, Object?>>>{};
    const names = {
      'patients',
      'admissions',
      'visits',
      'vital_readings',
      'vital_values',
      'exam_requests',
      'exam_results',
      'exam_request_events',
      'exam_result_values',
      'bed_assignments',
      'beds',
      'rooms',
      'accounts',
      'devices',
      'units',
      'roles',
      'priority_levels',
      'admission_statuses',
      'clinical_notes',
      'care_plans',
      'care_tasks',
      'diagnoses',
      'reminders',
    };
    for (final table in db.allTables.where(
      (t) => names.contains(t.actualTableName),
    )) {
      final rows = await db
          .customSelect(
            'SELECT * FROM "${table.actualTableName}" WHERE establishment_id = ?',
            variables: [Variable(account.establishmentId)],
          )
          .get();
      index[table.actualTableName] = {
        for (final r in rows) r.read<String>('id'): r.data,
      };
    }
    return AuditResolver(index, account);
  }
}
