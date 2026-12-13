import 'package:lopitalo/core/sync/sync_operation.dart';
import '../../domain/entities/backend_sync.dart';
import 'backend_sync_exception.dart';

/// Le parseur commun peut aussi servir à un adaptateur HTTP propriétaire.
BackendSyncPage decodeBackendPage(Object? value, BackendSyncRequest request) {
  try {
    final json = Map<String, Object?>.from(value! as Map);
    if (json['protocol_version'] != 1 ||
        json['establishment_id'] != request.establishmentId ||
        json['device_id'] != request.deviceId) {
      throw const FormatException();
    }
    final cursor = json['cursor']! as String;
    final more = json['has_more']! as bool;
    final ops = (json['operations']! as List)
        .map((o) => SyncOperation.fromJson(Map<String, Object?>.from(o as Map)))
        .toList();
    final acks = (json['acknowledged_ids']! as List).cast<String>();
    final offered = request.operations.map((o) => o.id).toSet();
    if (cursor.isEmpty ||
        cursor.length > 1024 ||
        ops.length + (json['snapshots']! as List).length > request.limit ||
        acks.length != acks.toSet().length ||
        !offered.containsAll(acks) ||
        ops.any((o) => o.establishmentId != request.establishmentId) ||
        (more && cursor == request.cursor)) {
      throw const FormatException();
    }
    return BackendSyncPage(
      acknowledgedIds: acks.toSet(),
      operations: ops,
      cursor: cursor,
      hasMore: more,
      serverTime: DateTime.parse(json['server_time']! as String).toUtc(),
      snapshots: (json['snapshots']! as List)
          .map((r) => Map<String, Object?>.from(r as Map))
          .toList(),
      devices: (json['devices']! as List)
          .map((d) => Map<String, Object?>.from(d as Map))
          .toList(),
    );
  } catch (_) {
    throw const BackendSyncException(
      'Réponse de synchronisation invalide. Les données locales sont conservées.',
      retryable: false,
    );
  }
}
