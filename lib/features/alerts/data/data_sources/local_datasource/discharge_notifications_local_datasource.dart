import 'package:drift/drift.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/core/database/database_manager.dart';
import 'package:timezone/timezone.dart' as tz;
import '../../../domain/entities/discharge_calendar.dart';
import '../../../domain/entities/notification_target.dart';
import 'discharge_calendar_zone.dart';
import 'discharge_notification_gateway.dart';

class DischargeNotificationsLocalDataSource {
  DischargeNotificationsLocalDataSource({
    required this.manager,
    required this.current,
    required this.gateway,
    DateTime Function()? now,
  }) : now = now ?? DateTime.now;

  final DatabaseManager manager;
  final CurrentAccountHolder current;
  final DischargeNotificationGateway gateway;
  final DateTime Function() now;
  static const kind = 'discharge_daily';
  bool _wasOpen = false;

  Future<void> reconcile() async {
    if (!manager.isOpen) {
      // Au démarrage, Auth n'a pas encore ouvert la base : les alarmes
      // persistantes doivent survivre jusqu'au prochain déverrouillage.
      if (_wasOpen) await gateway.cancelPending();
      _wasOpen = false;
      return;
    }
    _wasOpen = true;
    final db = manager.db;
    final saved = await (db.select(
      db.scheduledNotifications,
    )..where((n) => n.kind.equals(kind))).get();
    final account = current.valueOrNull;
    if (account == null) {
      final session = await db.select(db.localSession).getSingleOrNull();
      // Le verrouillage conserve les rappels génériques ; la déconnexion les retire.
      if (session?.accountId != null) return;
      for (final row in saved) {
        await _cancel(db, row.osId);
      }
      return;
    }
    final establishment = await (db.select(
      db.establishments,
    )..where((e) => e.id.equals(account.establishmentId))).getSingle();
    final location = DischargeCalendarZone.location(establishment.timezone);
    final localNow = tz.TZDateTime.from(now(), location);
    final rules =
        await (db.select(db.alertRules)..where(
              (r) =>
                  r.establishmentId.equals(account.establishmentId) &
                  r.alertType.equals('discharge_overdue') &
                  r.deletedAt.isNull(),
            ))
            .get();
    final enabled = !rules.any((r) => !r.enabled);
    final rows = enabled && account.can('patient.read')
        ? await (db.select(db.admissions)..where(
                (a) =>
                    a.establishmentId.equals(account.establishmentId) &
                    a.deletedAt.isNull() &
                    a.dischargedAt.isNull() &
                    a.plannedDischargeAt.isNotNull(),
              ))
              .get()
        : const <AdmissionRow>[];
    final counts = DischargeCalendar.dailyCounts([
      for (final row in rows)
        if (account.covers(row.unitId))
          tz.TZDateTime.from(row.plannedDischargeAt!, location),
    ], localNow);
    for (final row in saved) {
      if (!counts.containsKey(row.osId) ||
          !row.refId.startsWith('${account.accountId}:')) {
        await _cancel(db, row.osId);
      }
    }
    if (counts.isEmpty) return;
    if (!await gateway.prepare()) {
      for (final row in saved) {
        await _cancel(db, row.osId);
      }
      return;
    }
    final payload = NotificationTarget.patients(
      accountId: account.accountId,
    ).encode();
    for (final entry in counts.entries) {
      final key = entry.key;
      // « v2 » : recrée les rappels programmés sans destination.
      final token = '${account.accountId}:$key:${entry.value}:v2';
      final receiptId = '$kind:${account.accountId}:$key';
      final at = tz.TZDateTime(
        location,
        key ~/ 10000,
        key ~/ 100 % 100,
        key % 100,
        8,
      );
      final old = saved
          .where(
            (r) => r.osId == key && r.refId.startsWith('${account.accountId}:'),
          )
          .firstOrNull;
      if (!at.isAfter(localNow)) {
        final sent = await (db.select(
          db.notifications,
        )..where((n) => n.id.equals(receiptId))).getSingleOrNull();
        if (sent != null) continue;
        // Une programmation échue appartient au système, même appli fermée.
        if (old == null || old.fireAt.isAfter(localNow)) {
          await gateway.show(key, entry.value, payload: payload);
        }
        await db
            .into(db.notifications)
            .insertOnConflictUpdate(
              NotificationsCompanion.insert(
                id: receiptId,
                accountId: account.accountId,
                type: kind,
                title: 'Sorties prévues aujourd’hui',
                body: '${entry.value} sortie(s) prévue(s)',
                createdAt: localNow.toUtc(),
              ),
            );
      } else if (old?.refId != token) {
        await gateway.schedule(key, entry.value, at, payload: payload);
      }
      await db
          .into(db.scheduledNotifications)
          .insertOnConflictUpdate(
            ScheduledNotificationsCompanion.insert(
              osId: Value(key),
              kind: kind,
              refId: token,
              fireAt: at.toUtc(),
            ),
          );
    }
  }

  Future<void> _cancel(AppDatabase db, int id) async {
    await gateway.cancel(id);
    await (db.delete(
      db.scheduledNotifications,
    )..where((n) => n.osId.equals(id))).go();
  }
}
