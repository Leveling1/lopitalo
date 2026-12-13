import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/unseen_notification_gateway.dart';
import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/unseen_notifications_local_datasource.dart';
import 'package:lopitalo/features/alerts/data/repositories/unseen_notifications_repository_impl.dart';
import 'package:lopitalo/features/alerts/domain/usecases/reconcile_unseen_notifications.dart';
import '../access/current_account.dart';
import '../clinical/clinical_context.dart';
import '../database/database_manager.dart';
import '../database/services/account_directory.dart';
import '../database/services/clinical_reader.dart';
import '../usecases/usecase.dart';

/// Composition sans écran, pour les données reçues par le worker de synchro.
Future<bool> reconcileBackgroundUnseenNotifications(
  DatabaseManager manager, {
  UnseenNotificationGateway? gateway,
}) async {
  final db = manager.db;
  final session = await db.select(db.localSession).getSingleOrNull();
  final current = CurrentAccountHolder();
  final directory = AccountDirectory(manager);
  final accountId = session?.accountId;
  final account = accountId == null
      ? null
      : await directory.findById(accountId);
  gateway ??= SystemUnseenNotificationGateway(requestPermission: false);
  final device = session == null
      ? null
      : await (db.select(
          db.devices,
        )..where((d) => d.id.equals(session.deviceId))).getSingleOrNull();
  if (device == null ||
      device.deletedAt != null ||
      device.revokedAt != null ||
      (accountId != null &&
          (account == null ||
              account.deletedAt != null ||
              account.status != 'active'))) {
    await gateway.cancelPending();
    await (db.delete(
          db.scheduledNotifications,
        )..where((n) => n.kind.equals(UnseenNotificationsLocalDataSource.kind)))
        .go();
    return true;
  }
  if (accountId != null) current.value = await directory.loadAccount(accountId);
  final run = ReconcileUnseenNotifications(
    UnseenNotificationsRepositoryImpl(
      UnseenNotificationsLocalDataSource(
        manager: manager,
        current: current,
        reader: ClinicalReader(manager, ClinicalContext(), current),
        gateway: gateway,
      ),
    ),
  );
  return (await run(NoParams())).isRight();
}
