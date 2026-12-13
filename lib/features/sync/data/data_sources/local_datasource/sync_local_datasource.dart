import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:lopitalo/core/database/database_manager.dart';
import 'package:lopitalo/core/database/device_context.dart';
import 'package:lopitalo/core/enums/enums.dart';
import '../../../domain/entities/sync_data.dart';

/// État de synchronisation lu uniquement dans la base locale.
class SyncLocalDataSource {
  SyncLocalDataSource({required this.manager, required this.context});
  final DatabaseManager manager;
  final DeviceContextHolder context;
  Future<SyncData> readSyncData() async {
    final db = manager.db;
    final id = context.value.establishmentId;
    final devices = await (db.select(
      db.devices,
    )..where((d) => d.establishmentId.equals(id))).get();
    final peers = await db.select(db.syncPeers).get();
    final ops =
        await (db.select(db.ops)..where(
              (o) => o.establishmentId.equals(id) & o.serverReceivedAt.isNull(),
            ))
            .get();
    final establishment = await (db.select(
      db.establishments,
    )..where((e) => e.id.equals(id))).getSingle();
    final last = peers.isEmpty
        ? null
        : peers.reduce(
            (a, b) => a.lastExchangeAt.isAfter(b.lastExchangeAt) ? a : b,
          );
    return SyncData(
      stateTitle: kIsWeb ? 'Partage local indisponible' : 'Partage local',
      stateTitleDesktop: 'Synchronisation locale',
      stateDetail: kIsWeb
          ? 'Le web utilise uniquement le serveur.'
          : 'Connectez les téléphones au même Wi-Fi, même sans internet.',
      pendingCount: ops.length,
      pending: [('Modifications', ops.length)],
      pendingSummary: '${ops.length} modifications en attente du serveur',
      nearby: [],
      establishment: establishment.name,
      countdown: '',
      partner: last?.peerDeviceId ?? '',
      sent: last?.sentCount ?? 0,
      toSend: last?.sentCount ?? 0,
      received: last?.receivedCount ?? 0,
      toReceive: last?.receivedCount ?? 0,
      receivedDetail: last == null
          ? 'Aucun échange'
          : last.lastExchangeAt.toLocal().toString(),
      conflictSubject: '',
      conflictIntro: 'La fusion est automatique, champ par champ.',
      versions: [],
      conflictNote: '',
      devices: devices.map((d) {
        final matches = peers.where((p) => p.peerDeviceId == d.id);
        return SyncDevice(
          name: d.label ?? d.platform,
          service: d.platform,
          lastExchange: matches.isEmpty
              ? 'Jamais'
              : matches.first.lastExchangeAt.toLocal().toString(),
          pending: '',
          status: d.revokedAt == null ? 'Enrôlé' : 'Révoqué',
          tone: d.revokedAt == null ? StatusTone.active : StatusTone.inactive,
        );
      }).toList(),
    );
  }
}
