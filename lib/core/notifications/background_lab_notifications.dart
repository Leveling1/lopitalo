import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/lab_result_notification_gateway.dart';
import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/lab_result_notifications_local_datasource.dart';
import 'package:lopitalo/features/alerts/data/repositories/lab_result_notifications_repository_impl.dart';
import 'package:lopitalo/features/alerts/domain/usecases/reconcile_lab_result_notifications.dart';
import '../access/current_account.dart';
import '../database/database_manager.dart';
import '../database/services/account_directory.dart';
import '../usecases/usecase.dart';

/// Un réveil distant ne constitue jamais une autorisation de notifier.
Future<bool> reconcileBackgroundLabNotifications(
  DatabaseManager manager, {
  LabResultNotificationGateway? gateway,
}) async {
  final db = manager.db;
  final session = await db.select(db.localSession).getSingleOrNull();
  final id = session?.accountId;
  if (session == null || id == null || session.unlockedUntil == null) {
    return true;
  }
  final device = await (db.select(
    db.devices,
  )..where((d) => d.id.equals(session.deviceId))).getSingleOrNull();
  if (device == null ||
      device.accountId != id ||
      device.establishmentId != session.establishmentId ||
      device.revokedAt != null ||
      device.deletedAt != null) {
    return true;
  }
  final directory = AccountDirectory(manager);
  final account = await directory.findById(id);
  if (account == null ||
      account.status != 'active' ||
      account.deletedAt != null ||
      account.establishmentId != session.establishmentId) {
    return true;
  }
  final current = CurrentAccountHolder()
    ..value = await directory.loadAccount(id);
  final run = ReconcileLabResultNotifications(
    LabResultNotificationsRepositoryImpl(
      LabResultNotificationsLocalDataSource(
        manager: manager,
        current: current,
        gateway:
            gateway ??
            SystemLabResultNotificationGateway(requestPermission: false),
      ),
    ),
  );
  return (await run(NoParams())).isRight();
}
