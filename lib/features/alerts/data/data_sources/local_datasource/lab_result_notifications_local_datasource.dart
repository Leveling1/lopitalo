import 'package:drift/drift.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/core/database/database_manager.dart';
import '../../../domain/entities/notification_target.dart';
import 'lab_result_notification_gateway.dart';

/// Les résultats synchronisés déclenchent aussi la notification sur cet appareil.
class LabResultNotificationsLocalDataSource {
  LabResultNotificationsLocalDataSource({
    required this.manager,
    required this.current,
    required this.gateway,
  });
  final DatabaseManager manager;
  final CurrentAccountHolder current;
  final LabResultNotificationGateway gateway;
  static const kind = 'lab_result_available';

  Future<void> reconcile() async {
    final account = current.valueOrNull;
    if (!manager.isOpen || account == null || !account.can('lab.request')) {
      return;
    }
    final db = manager.db;
    final rows =
        await (db.select(db.examResults).join([
              innerJoin(
                db.examRequests,
                db.examRequests.id.equalsExp(db.examResults.requestId),
              ),
            ])..where(
              db.examResults.deletedAt.isNull() &
                  db.examRequests.deletedAt.isNull() &
                  db.examRequests.establishmentId.equals(
                    account.establishmentId,
                  ) &
                  db.examRequests.patientId.equalsExp(
                    db.examResults.patientId,
                  ) &
                  db.examRequests.requestedBy.equals(account.accountId) &
                  db.examResults.establishmentId.equals(
                    account.establishmentId,
                  ),
            ))
            .get();
    for (final row in rows) {
      final result = row.readTable(db.examResults);
      final request = row.readTable(db.examRequests);
      if (!account.covers(request.requestingUnitId)) {
        continue;
      }
      final id = '$kind:${account.accountId}:${result.id}';
      final sent = await (db.select(
        db.notifications,
      )..where((n) => n.id.equals(id))).getSingleOrNull();
      if (sent != null) continue;
      // La session peut avoir changé pendant les lectures asynchrones.
      if (current.valueOrNull?.accountId != account.accountId) return;
      // Empreinte stable, hors de la plage réservée aux rappels de sorties.
      var osId = 17;
      for (final c in id.codeUnits) {
        osId = (osId * 31 + c) % 10000000;
      }
      // Le worker et le premier plan peuvent lire le même résultat.
      // Réservation atomique, récupérable si le processus s'arrête.
      final now = DateTime.now().toUtc();
      final claim = -osId - 1;
      final until = now.add(const Duration(minutes: 2));
      final acquired = await db.customUpdate(
        'INSERT INTO scheduled_notifications(os_id,kind,ref_id,fire_at) '
        "SELECT ?, 'lab_delivery', ?, ? WHERE NOT EXISTS "
        '(SELECT 1 FROM notifications WHERE id=?) '
        'ON CONFLICT(os_id) DO UPDATE SET ref_id=excluded.ref_id,fire_at=excluded.fire_at '
        "WHERE kind='lab_delivery' AND fire_at<?",
        variables: [
          Variable(claim),
          Variable(id),
          Variable(until),
          Variable(id),
          Variable(now),
        ],
      );
      if (acquired == 0) continue;
      try {
        final session = await db.select(db.localSession).getSingleOrNull();
        if (session?.accountId != account.accountId ||
            session?.unlockedUntil == null ||
            current.valueOrNull?.accountId != account.accountId) {
          return;
        }
        final payload = NotificationTarget.patient(
          accountId: account.accountId,
          patientId: result.patientId,
          admissionId: request.admissionId,
        ).encode();
        if (!await gateway.show(osId, payload: payload)) return;
        await db
            .into(db.notifications)
            .insertOnConflictUpdate(
              NotificationsCompanion.insert(
                id: id,
                accountId: account.accountId,
                type: kind,
                patientId: Value(result.patientId),
                refTable: const Value('exam_results'),
                refId: Value(result.id),
                title: 'Résultat d’examen disponible',
                body: 'Une réponse à votre demande est disponible.',
                createdAt: result.enteredAt,
              ),
            );
      } finally {
        await (db.delete(db.scheduledNotifications)..where(
              (n) =>
                  n.osId.equals(claim) &
                  n.kind.equals('lab_delivery') &
                  n.refId.equals(id) &
                  n.fireAt.equals(until),
            ))
            .go();
      }
    }
  }
}
