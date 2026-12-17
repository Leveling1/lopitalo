import 'dart:math' as math;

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
import 'package:lopitalo/core/sync/sync_operation.dart';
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

  /// Modifications refusées une à une par le serveur, et quand. Elles restent
  /// dans le journal et sont proposées de nouveau après [refusalPause].
  final _refused = <String, DateTime>{};
  static const refusalPause = Duration(minutes: 30);

  /// Essais consacrés à isoler des refus pendant une synchronisation.
  static const _maxRefusals = 40;

  static const _refusal =
      'Le serveur a refusé certaines modifications. Elles restent sur cet '
      'appareil ; le reste est envoyé.';

  Set<String> _excluded() {
    final since = now().subtract(refusalPause);
    _refused.removeWhere((_, at) => at.isBefore(since));
    return _refused.keys.toSet();
  }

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
      var refusals = 0;
      var size = BackendSyncStore.maxBatch;
      var readOnly = false;
      for (var round = 0; round < maxRounds;) {
        final excluded = _excluded();
        final pending = !readOnly && refusals < _maxRefusals
            ? await store.pending(limit: size, excluding: excluded)
            : const <SyncOperation>[];
        final request = BackendSyncRequest(
          establishmentId: device.establishmentId,
          deviceId: device.deviceId,
          accountId: origin.accountId!,
          operations: pending,
          enrollment: await store.enrollment(),
          cursor: (await store.checkpoint())?.cursor,
        );
        BackendSyncPage page;
        try {
          page = await backend.exchange(request);
        } on BackendSyncException catch (failure) {
          if (!failure.canPull || pending.isEmpty) rethrow;
          // Le serveur refuse un lot entier pour une seule modification. On
          // réduit le lot jusqu'à l'isoler : tout le reste doit partir, sinon
          // un refus bloquerait les dossiers des patients pour toujours.
          // Après le premier refus, une lecture seule vérifie d'abord que cet
          // appareil a encore accès : sinon, rien n'est essayé de plus.
          readOnly = refusals == 0;
          refusals++;
          if (pending.length == 1) {
            _refused[pending.single.id] = now();
          } else {
            size = math.max(1, pending.length ~/ 2);
          }
          continue;
        }
        round++;
        if (readOnly) {
          readOnly = false;
        } else {
          size = math.min(size * 2, BackendSyncStore.maxBatch);
        }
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
        final left = refusals < _maxRefusals
            ? await store.pending(limit: 1, excluding: _excluded())
            : const <SyncOperation>[];
        if (!page.hasMore && left.isEmpty) {
          final kept = await store.pending(limit: 1);
          if (kept.isNotEmpty) {
            error = _refusal;
            return const Left(PartialSyncFailure(_refusal));
          }
          return Right(BackendSyncResult(sent: sent, received: received));
        }
        if (request.operations.isNotEmpty &&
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
