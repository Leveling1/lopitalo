import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/clinical/clinical_format.dart';
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/core/database/database_manager.dart';
import 'package:lopitalo/core/sync/hlc.dart';
import 'package:lopitalo/features/audit/data/models/audit_labels.dart';
import 'package:lopitalo/features/audit/data/models/audit_resolver.dart';
import 'package:lopitalo/features/audit/data/models/audit_view.dart';
import 'package:lopitalo/features/audit/domain/entities/audit_data.dart';
import 'package:lopitalo/features/audit/domain/entities/audit_filter.dart';

/// Lecture locale uniquement. Les consultations ne passent jamais par le
/// journal des modifications, même si leur synchronisation utilise `ops`.
class AuditLocalDataSource {
  AuditLocalDataSource({
    required this._manager,
    required this._current,
    required this._context,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;
  final DatabaseManager _manager;
  final CurrentAccountHolder _current;
  final ClinicalContext _context;
  final DateTime Function() _now;
  AppDatabase get _db => _manager.db;

  Future<AuditData> readAuditData([
    AuditFilter filter = const AuditFilter(),
    bool accesses = false,
  ]) async {
    final account = _current.value;
    final now = _now();
    final resolver = await AuditResolver.load(_db, account);
    final events = <AuditEvent>[];
    final authors = <String>{};
    if (accesses) {
      final query = _db.select(_db.recordAccessLogs)
        ..where((l) => l.establishmentId.equals(account.establishmentId))
        ..orderBy([
          (l) => OrderingTerm.desc(l.openedAt),
          (l) => OrderingTerm.desc(l.id),
        ]);
      for (final l in await query.get()) {
        final links = resolver.links('record_access_logs', l.id, {
          'patient_id': l.patientId,
          'admission_id': l.admissionId,
          'visit_id': l.visitId,
        });
        if (!resolver.visible(links)) continue;
        final action = AuditLabels.contexts[l.context] ?? 'Dossier consulté';
        final event = _event(
          resolver,
          id: l.id,
          accountId: l.accountId,
          deviceId: l.deviceId,
          table: 'record_access_logs',
          operation: l.context,
          at: l.openedAt,
          action: action,
          links: links,
          now: now,
        );
        if (event.accountId != null) authors.add(event.accountId!);
        if (_matches(event, filter, now)) events.add(event);
      }
    } else {
      final ops =
          await (_db.select(_db.ops)
                ..where(
                  (o) =>
                      o.establishmentId.equals(account.establishmentId) &
                      o.targetTable.equals('record_access_logs').not(),
                )
                ..orderBy([
                  (o) => OrderingTerm.asc(o.hlc),
                  (o) => OrderingTerm.asc(o.id),
                ]))
              .get();
      // Le journal stocke les nouvelles valeurs : on rejoue les opérations
      // antérieures pour retrouver les anciennes, sans modifier la base.
      final previous = <String, Map<String, Object?>>{};
      for (final op in ops) {
        Map<String, Object?> changes;
        try {
          changes = Map<String, Object?>.from(
            jsonDecode(op.changesJson) as Map,
          );
        } on FormatException {
          changes = {};
        } on TypeError {
          changes = {};
        }
        final key = '${op.targetTable}/${op.rowId}';
        final old = previous[key] ?? const <String, Object?>{};
        final snapshot = {...old, ...changes};
        previous[key] = snapshot;
        final links = resolver.links(op.targetTable, op.rowId, snapshot);
        if (!resolver.visible(links)) continue;
        final differences = <(String, String)>[];
        final details = <String>[];
        for (final field in changes.keys) {
          final label = AuditLabels.fields[field];
          if (label == null) continue;
          final value = resolver.value(field, changes[field]);
          if (op.action != 'insert' &&
              old.containsKey(field) &&
              old[field] != changes[field]) {
            differences.add((
              '$label : ${resolver.value(field, old[field])}',
              '$label : $value',
            ));
          } else {
            details.add('$label : $value');
          }
        }
        final at = DateTime.fromMillisecondsSinceEpoch(
          Hlc.parse(op.hlc).millis,
          isUtc: true,
        );
        final event = _event(
          resolver,
          id: op.id,
          accountId: op.accountId,
          deviceId: op.deviceId,
          table: op.targetTable,
          operation: op.action,
          at: at,
          receivedAt: op.serverReceivedAt,
          action: AuditLabels.action(op.targetTable, op.action, changes),
          links: links,
          now: now,
          change: differences.isEmpty
              ? null
              : (
                  differences.map((d) => d.$1).join(' · '),
                  differences.map((d) => d.$2).join(' · '),
                ),
          detail: details.isEmpty ? null : details.join(' · '),
        );
        if (event.accountId != null) authors.add(event.accountId!);
        if (_matches(event, filter, now)) events.add(event);
      }
      // Le tri HLC est conservé, y compris pour les compteurs d'une même ms.
      events.setAll(0, events.reversed.toList());
    }
    final patientId =
        filter.patientId ??
        (filter.admissionId == null
            ? _context.patientId
            : resolver.row('admissions', filter.admissionId)['patient_id']
                  as String?);
    final admissionId = filter.admissionId ?? _context.admissionId;
    final recordEvents = patientId == null
        ? <AuditEvent>[]
        : events
              .where(
                (e) =>
                    e.patientId == patientId &&
                    (admissionId == null || e.admissionId == admissionId),
              )
              .toList();
    final unitId = _context.unitId;
    return AuditView.data(
      events: events,
      recordEvents: recordEvents,
      patient:
          patientId == null ||
              !resolver.visible(resolver.links('patients', patientId, {}))
          ? ''
          : resolver.name('patients', patientId),
      service: unitId == null
          ? 'Établissement'
          : resolver.name('units', unitId),
      accounts: [for (final id in authors) (id, resolver.name('accounts', id))],
      canReadAccesses: account.can(Permissions.auditAccessRead),
      accesses: accesses,
      day: switch (filter.period) {
        AuditPeriod.all => 'Toutes les dates',
        AuditPeriod.today => ClinicalFormat.date(now),
        AuditPeriod.week => '7 derniers jours',
      },
    );
  }

  bool _matches(AuditEvent e, AuditFilter f, DateTime now) {
    final local = now.toLocal();
    final start = switch (f.period) {
      AuditPeriod.all => null,
      AuditPeriod.today => DateTime(local.year, local.month, local.day),
      AuditPeriod.week => now.subtract(const Duration(days: 7)),
    };
    if (start != null && e.occurredAt!.isBefore(start)) return false;
    if (f.accountId != null && f.accountId != e.accountId) return false;
    if (f.patientId != null && f.patientId != e.patientId) return false;
    if (f.admissionId != null && f.admissionId != e.admissionId) return false;
    if (f.since != null && e.occurredAt!.isBefore(f.since!)) return false;
    if (f.until != null && !e.occurredAt!.isBefore(f.until!)) return false;
    return switch (f.type) {
      'Admissions et sorties' => e.tableName == 'admissions',
      'Priorités' => e.action == 'Priorité modifiée',
      'Relevés' => e.tableName.startsWith('vital_'),
      'Examens' => e.tableName.startsWith('exam_'),
      'Comptes' => {
        'accounts',
        'account_roles',
        'account_units',
        'roles',
        'role_permissions',
      }.contains(e.tableName),
      _ => true,
    };
  }

  AuditEvent _event(
    AuditResolver r, {
    required String id,
    required String? accountId,
    required String deviceId,
    required String table,
    required String operation,
    required DateTime at,
    DateTime? receivedAt,
    required String action,
    required Map<String, Object?> links,
    required DateTime now,
    (String, String)? change,
    String? detail,
  }) {
    final author = r.name('accounts', accountId);
    final device = r.name('devices', deviceId);
    final patientId = links['patient_id'] as String?;
    final patient = patientId == null ? '—' : r.name('patients', patientId);
    final facts = <(String, String, bool)>[
      ('Patient', patient, false),
      ('Par', author, false),
      ('Quand', ClinicalFormat.dateTime(at), true),
      ('Appareil', device, false),
      (
        'Table',
        AuditLabels.tables[table] ??
            (table == 'record_access_logs'
                ? 'Consultations du dossier'
                : 'Autre élément'),
        false,
      ),
      ('Action', action, false),
      if (receivedAt != null)
        ('Reçu par le serveur', ClinicalFormat.dateTime(receivedAt), true),
    ];
    return AuditEvent(
      id: id,
      accountId: accountId,
      patientId: patientId,
      admissionId: links['admission_id'] as String?,
      device: device,
      tableName: table,
      operation: operation,
      occurredAt: at,
      receivedAt: receivedAt,
      time: ClinicalFormat.moment(at, now),
      text: [
        (
          patientId == null
              ? action
              : '$action${action.endsWith(' de') ? ' ' : ' · '}$patient',
          false,
        ),
      ],
      by: '$author · $device',
      author: author,
      authorRole: '',
      action: action,
      record: patient,
      change: change,
      detail: detail,
      facts: facts,
    );
  }
}
