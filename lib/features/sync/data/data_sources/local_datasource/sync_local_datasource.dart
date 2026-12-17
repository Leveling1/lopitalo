import 'package:lopitalo/core/clinical/clinical_format.dart';
import 'package:lopitalo/core/clinical/counted.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:lopitalo/core/database/database_manager.dart';
import 'package:lopitalo/core/database/device_context.dart';
import 'package:lopitalo/core/database/local_writer.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/extensions/device_platform.dart';
import '../../../domain/entities/sync_conflict.dart';
import '../../../domain/entities/sync_data.dart';
import 'sync_conflict_store.dart';

/// État de synchronisation lu uniquement dans la base locale.
class SyncLocalDataSource {
  SyncLocalDataSource({
    required this.manager,
    required this.context,
    this.writer,
    this.backendId = const String.fromEnvironment(
      'SYNC_BACKEND_ID',
      defaultValue: 'supabase',
    ),
  });
  final DatabaseManager manager;
  final DeviceContextHolder context;
  final LocalWriter? writer;
  final String backendId;

  static String _moment(DateTime? d) =>
      d == null ? 'Jamais' : ClinicalFormat.moment(d, DateTime.now());

  Stream<void> watch() {
    final db = manager.db;
    return db
        .customSelect(
          'SELECT COUNT(*) FROM ops',
          readsFrom: {
            db.ops,
            db.syncState,
            db.syncPeers,
            db.devices,
            db.fieldVersions,
            db.backendSyncReceipts,
            db.backendSyncCheckpoints,
          },
        )
        .watch()
        .map((_) {});
  }

  Future<void> resolve(ResolveSyncConflictParams params) =>
      SyncConflictStore(manager.db, context).resolve(params, writer!);

  Future<SyncData> readSyncData() => manager.db.transaction(() async {
    final db = manager.db;
    final own = context.value;
    final id = own.establishmentId;
    final deviceRows =
        await (db.select(db.devices).join([
              leftOuterJoin(
                db.accounts,
                db.accounts.id.equalsExp(db.devices.accountId),
              ),
            ])..where(
              db.devices.establishmentId.equals(id) &
                  db.devices.deletedAt.isNull(),
            ))
            .get();
    final devices = [for (final r in deviceRows) r.readTable(db.devices)];
    final owners = <String?, String>{
      for (final r in deviceRows)
        if (r.readTableOrNull(db.accounts) case final a?)
          a.id: '${a.firstName} ${a.lastName}'.trim(),
    };
    final known = {for (final d in devices) d.id: d};
    final peers =
        (await db.select(db.syncPeers).get())
            .where(
              (p) =>
                  known.containsKey(p.peerDeviceId) || p.transport == 'server',
            )
            .toList()
          ..sort((a, b) => b.lastExchangeAt.compareTo(a.lastExchangeAt));
    final vector = {
      for (final v in await db.select(db.syncState).get())
        v.originDeviceId: v.lastHlc,
    };
    final pending = await db
        .customSelect(
          'SELECT table_name, COUNT(*) AS n FROM ops o WHERE establishment_id=? AND NOT EXISTS '
          '(SELECT 1 FROM backend_sync_receipts r WHERE r.backend_id=? AND r.operation_id=o.id) '
          'GROUP BY table_name ORDER BY table_name',
          variables: [Variable(id), Variable(backendId)],
        )
        .get();
    const labels = {
      'patients': 'Dossiers',
      'visits': 'Consultations',
      'admissions': 'Admissions et sorties',
      'bed_assignments': 'Affectations de lits',
      'diagnoses': 'Diagnostics',
      'medical_history': 'Antécédents',
      'allergies': 'Allergies',
      'vital_readings': 'Relevés',
      'vital_values': 'Valeurs des relevés',
      'care_plans': 'Conduites à tenir',
      'clinical_notes': 'Transmissions',
      'exam_requests': 'Demandes d’examens',
      'exam_request_events': 'Suivi des examens',
      'exam_results': 'Résultats d’examens',
      'exam_result_values': 'Valeurs des résultats',
      'accounts': 'Comptes',
      'roles': 'Rôles',
      'role_permissions': 'Permissions',
      'account_roles': 'Attributions de rôles',
      'account_units': 'Rattachements aux services',
      'devices': 'Appareils',
      'establishments': 'Établissement',
      'establishment_settings': 'Paramètres',
      'establishment_modules': 'Modules',
      'units': 'Services',
      'rooms': 'Salles',
      'beds': 'Lits',
      'priority_levels': 'Niveaux de priorité',
      'admission_statuses': 'États des admissions',
      'visit_types': 'Types de consultations',
      'vital_parameters': 'Paramètres de constantes',
      'vital_normal_ranges': 'Normes des constantes',
      'exam_types': 'Types d’examens',
      'exam_parameters': 'Paramètres d’examens',
      'alert_rules': 'Règles d’alerte',
      'custom_fields': 'Champs personnalisés',
      'custom_field_values': 'Valeurs personnalisées',
      'reminders': 'Rappels',
      'record_access_logs': 'Consultations des dossiers',
    };
    final counts = [
      for (final row in pending)
        (
          labels[row.read<String>('table_name')] ?? 'Autres modifications',
          row.read<int>('n'),
        ),
    ];
    final total = counts.fold<int>(0, (n, e) => n + e.$2);
    final establishment = await (db.select(
      db.establishments,
    )..where((e) => e.id.equals(id))).getSingle();
    final conflicts = await SyncConflictStore(db, context).read();
    final last = peers.firstOrNull;
    final versions = conflicts.firstOrNull?.versions ?? <ConflictVersion>[];
    final checkpoint =
        await (db.select(db.backendSyncCheckpoints)..where(
              (s) =>
                  s.backendId.equals(backendId) &
                  s.establishmentId.equals(id) &
                  s.deviceId.equals(own.deviceId),
            ))
            .getSingleOrNull();
    final serverDetail =
        checkpoint?.lastError ??
        (checkpoint?.lastSuccessAt == null
            ? 'Envoi automatique au serveur dès qu’une connexion est disponible.'
            : 'Dernier échange serveur : ${ClinicalFormat.moment(checkpoint!.lastSuccessAt!, DateTime.now())}.');
    return SyncData(
      stateTitle: 'Synchronisation automatique',
      stateTitleDesktop: 'Synchronisation automatique',
      stateDetail:
          '${kIsWeb ? "Le partage local nécessite un téléphone." : "Connectez les téléphones au même Wi-Fi, même sans internet."} $serverDetail',
      pendingCount: total,
      pending: counts,
      pendingSummary: '${counted(total, 'modification')} en attente du serveur',
      // Un appareil connu n'est pas une preuve de présence sur le réseau.
      nearby: const [],
      establishment: establishment.name,
      countdown: '',
      partner: last == null
          ? 'Appareils du réseau local'
          : last.transport == 'server'
          ? 'Serveur'
          : known[last.peerDeviceId]?.label ??
                owners[known[last.peerDeviceId]?.accountId] ??
                devicePlatformName(known[last.peerDeviceId]?.platform),
      sent: last?.sentCount ?? 0,
      toSend: last?.sentCount ?? 0,
      received: last?.receivedCount ?? 0,
      toReceive: last?.receivedCount ?? 0,
      receivedDetail: last == null
          ? 'Aucun échange terminé'
          : 'Dernier échange : ${ClinicalFormat.moment(last.lastExchangeAt, DateTime.now())}',
      conflictSubject: conflicts.isEmpty
          ? 'Aucune version à revoir'
          : conflicts.first.subject,
      conflictIntro: conflicts.isEmpty
          ? 'Aucune version à revoir.'
          : 'Deux appareils ont modifié ce champ. La version la plus récente est appliquée ; vous pouvez confirmer une autre valeur.',
      versions: versions,
      conflicts: conflicts,
      conflictNote:
          'Le choix est une nouvelle modification signée. Les anciennes valeurs restent dans le journal. Les relevés et les notes sont tous conservés.',
      devices: [
        for (final d in devices)
          SyncDevice(
            // Deux téléphones Android se distinguent par leur propriétaire.
            name:
                d.label ??
                owners[d.accountId] ??
                devicePlatformName(d.platform),
            service: devicePlatformName(d.platform),
            lastExchange: _moment(
              peers
                  .where((p) => p.peerDeviceId == d.id)
                  .firstOrNull
                  ?.lastExchangeAt,
            ),
            pending: d.id == own.deviceId
                ? '$total vers le serveur'
                : 'Inconnu',
            status: d.revokedAt != null
                ? 'Révoqué'
                : d.id == own.deviceId
                ? 'Cet appareil'
                : vector.containsKey(d.id)
                ? 'Journal reçu'
                : 'Enrôlé',
            tone: d.revokedAt == null ? StatusTone.active : StatusTone.inactive,
          ),
      ],
    );
  });
}
