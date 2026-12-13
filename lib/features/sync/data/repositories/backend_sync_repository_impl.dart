import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/database/database_manager.dart';
import 'package:lopitalo/core/database/device_context.dart';
import 'package:lopitalo/core/database/local_writer.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import '../../domain/entities/backend_sync.dart';
import '../../domain/repositories/backend_sync_repository.dart';
import '../../domain/repositories/sync_backend.dart';
import '../backend/backend_sync_exception.dart';
import '../backend/backend_sync_store.dart';

class BackendSyncRepositoryImpl implements BackendSyncRepository {
  BackendSyncRepositoryImpl({
    required this.manager,
    required this.context,
    required this.backend,
    required this.clinical,
    required this.writer,
    this.maxRounds = 8,
    DateTime Function()? now,
  }) : now = now ?? DateTime.now;
  final DatabaseManager manager;
  final DeviceContextHolder context;
  final SyncBackend backend;
  final ClinicalContext clinical;
  final LocalWriter writer;
  final DateTime Function() now;
  final int maxRounds;

  Future<Either<Failure, BackendSyncResult>>? _active;

  @override
  Future<Either<Failure, BackendSyncResult>> synchronize() =>
      _active ??= _synchronize().whenComplete(() => _active = null);

  Future<Either<Failure, BackendSyncResult>> _synchronize() async {
    if (!backend.configured) {
      return const Right(
        BackendSyncResult(
          skipped: true,
          skipReason: BackendSyncSkipReason.unconfigured,
        ),
      );
    }
    if (!manager.isOpen || !context.hasValue) {
      return const Right(
        BackendSyncResult(
          skipped: true,
          skipReason: BackendSyncSkipReason.unattached,
        ),
      );
    }
    final device = context.value;
    final db = manager.db;
    final store = BackendSyncStore(db, device, backend.id);
    final owner = LocalWriter.newId();
    var acquired = false;
    String? error;
    try {
      final origin = await (db.select(
        db.devices,
      )..where((d) => d.id.equals(device.deviceId))).getSingleOrNull();
      if (origin == null ||
          origin.revokedAt != null ||
          origin.deletedAt != null ||
          origin.accountId == null) {
        return const Left(
          AccessRevokedFailure('Appareil non enrôlé ou révoqué.'),
        );
      }
      acquired = await store.acquire(owner, now().toUtc());
      if (!acquired)
        return const Right(
          BackendSyncResult(
            skipped: true,
            skipReason: BackendSyncSkipReason.busy,
          ),
        );
      var sent = 0;
      var received = 0;
      for (var round = 0; round < maxRounds; round++) {
        final pending = await store.pending();
        final request = BackendSyncRequest(
          establishmentId: device.establishmentId,
          deviceId: device.deviceId,
          accountId: origin.accountId!,
          operations: pending,
          enrollment: await store.enrollment(),
          cursor: (await store.checkpoint())?.cursor,
        );
        final page = await backend.exchange(request);
        if (!manager.isOpen ||
            !identical(manager.db, db) ||
            !context.hasValue ||
            context.value.deviceId != device.deviceId) {
          throw StateError('Contexte modifié.');
        }
        received += await store.commit(request, page, owner, now().toUtc());
        sent += page.acknowledgedIds.length;
        const accessTables = {
          'accounts',
          'roles',
          'role_permissions',
          'account_roles',
          'account_units',
          'devices',
        };
        if (page.operations.any((o) => accessTables.contains(o.table)) ||
            page.snapshots.any((s) => accessTables.contains(s['table']))) {
          clinical.notify(ClinicalChange.access);
        }
        writer.reset();
        if (page.operations.isNotEmpty || page.snapshots.isNotEmpty) {
          clinical.notify(ClinicalChange.data);
        }
        final remaining = (await store.pending(limit: 1)).isNotEmpty;
        if (!page.hasMore && !remaining) {
          return Right(BackendSyncResult(sent: sent, received: received));
        }
        if (pending.isNotEmpty &&
            page.acknowledgedIds.isEmpty &&
            !page.hasMore) {
          throw const BackendSyncException(
            'Le serveur n’a pas acquitté le lot. Nouvelle tentative automatique.',
          );
        }
      }
      return Right(
        BackendSyncResult(sent: sent, received: received, hasMore: true),
      );
    } on BackendSyncException catch (failure) {
      error = failure.message;
      return Left(
        failure.retryable
            ? ConnectionFailure(message: error)
            : ValidationFailure(error),
      );
    } catch (_) {
      error =
          'Synchronisation interrompue. Les modifications locales sont conservées.';
      return Left(StorageFailure(error));
    } finally {
      if (acquired && manager.isOpen && identical(manager.db, db)) {
        try {
          await store.release(owner, error: error);
        } catch (_) {
          // Si la base vient de fermer, le bail expirera sans perdre le journal.
        }
      }
    }
  }
}
