import 'package:lopitalo/core/notifications/background_unseen_notifications.dart';
import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/database/database_manager.dart';
import 'package:lopitalo/core/database/device_context.dart';
import 'package:lopitalo/core/database/local_writer.dart';
import 'package:lopitalo/core/database/services/local_session_store.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/security/device_keys.dart';
import 'package:lopitalo/core/security/secret_store.dart';
import 'package:lopitalo/core/sync/backend_credentials.dart';
import 'package:flutter/foundation.dart';
import '../backend/sync_backend_factory.dart';
import '../repositories/backend_sync_repository_impl.dart';

const backendSyncTask = 'com.lopitalo.backend-sync';

/// Point d'entrée conservé dans l'APK, exécuté dans un isolate sans écran.
@pragma('vm:entry-point')
void backendSyncDispatcher() {
  Workmanager().executeTask((task, input) async {
    WidgetsFlutterBinding.ensureInitialized();
    final secrets = DeviceSecretStore();
    final manager = DatabaseManager(secrets);
    try {
      // Ne jamais recréer une base effacée par une mesure de sécurité.
      if (!await manager.exists()) return true;
      final keys = DeviceKeys(secrets);
      if (!await keys.exists()) return true;
      await manager.open();
      final context = DeviceContextHolder();
      if (await LocalSessionStore(manager, context).restore() == null) {
        return true;
      }
      final result = await BackendSyncRepositoryImpl(
        manager: manager,
        context: context,
        backend: createSyncBackend(
          keys: keys,
          credentials: BackendCredentials(secrets, keys),
        ),
        writer: LocalWriter(manager, keys, context),
        clinical: ClinicalContext(),
        maxRounds: 1,
      ).synchronize();
      // Reprendre les nouvelles priorités avant de refermer l'isolate.
      if (!await reconcileBackgroundUnseenNotifications(manager)) return false;
      return await result.fold<Future<bool>>(
        (f) async => f is! ConnectionFailure && f is! StorageFailure,
        (r) async {
          if (r.hasMore) {
            final constraints = Constraints(networkType: NetworkType.connected);
            if (defaultTargetPlatform == TargetPlatform.iOS) {
              await Workmanager().registerProcessingTask(
                '$backendSyncTask.pending',
                '$backendSyncTask.pending',
                initialDelay: const Duration(seconds: 5),
                constraints: constraints,
              );
            } else {
              await Workmanager().registerOneOffTask(
                '$backendSyncTask.pending',
                backendSyncTask,
                existingWorkPolicy: ExistingWorkPolicy.update,
                constraints: constraints,
              );
            }
          }
          return true;
        },
      );
    } catch (_) {
      return false;
    } finally {
      await manager.close();
    }
  });
}
