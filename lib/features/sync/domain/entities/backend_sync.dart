import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/sync/sync_operation.dart';

/// Protocole Lopitalo v1, indépendant du transport et du fournisseur.
class BackendSyncRequest {
  const BackendSyncRequest({
    required this.establishmentId,
    required this.deviceId,
    required this.accountId,
    required this.operations,
    this.cursor,
    this.limit = 100,
    this.enrollment,
  });
  final String establishmentId;
  final String deviceId;
  final String accountId;
  final List<SyncOperation> operations;
  final String? cursor;
  final int limit;
  final SyncOperation? enrollment;

  Map<String, Object?> toJson() => {
    'protocol_version': 1,
    'establishment_id': establishmentId,
    'device_id': deviceId,
    'account_id': accountId,
    'operations': operations.map((o) => o.toJson()).toList(),
    if (enrollment != null) 'enrollment': enrollment!.toJson(),
    'cursor': cursor,
    'limit': limit,
  };
}

class BackendSyncPage {
  const BackendSyncPage({
    required this.acknowledgedIds,
    required this.operations,
    required this.cursor,
    required this.hasMore,
    required this.serverTime,
    this.devices = const [],
    this.snapshots = const [],
  });
  final Set<String> acknowledgedIds;
  final List<SyncOperation> operations;
  final String cursor;
  final bool hasMore;
  final DateTime serverTime;

  /// Registre authentifié des clés publiques, sans secret ni jeton.
  final List<Map<String, Object?>> devices;
  final List<Map<String, Object?>> snapshots;
}

enum BackendSyncSkipReason { unconfigured, unattached, busy }

/// Le serveur a répondu et pris le reste, mais refuse certaines modifications.
class PartialSyncFailure extends ValidationFailure {
  const PartialSyncFailure(super.text);
}

class BackendSyncResult {
  const BackendSyncResult({
    this.sent = 0,
    this.received = 0,
    this.hasMore = false,
    this.skipped = false,
    this.skipReason,
  });
  final int sent;
  final int received;
  final bool hasMore;
  final bool skipped;
  final BackendSyncSkipReason? skipReason;
}
