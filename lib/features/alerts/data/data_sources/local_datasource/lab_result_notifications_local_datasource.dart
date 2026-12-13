import 'package:drift/drift.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/core/database/database_manager.dart';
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
                  db.examRequests.requestedBy.equals(account.accountId) &
                  db.examResults.establishmentId.equals(
                    account.establishmentId,
                  ),
            ))
            .get();
    for (final row in rows) {
      final result = row.readTable(db.examResults);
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
      if (!await gateway.show(osId)) return;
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
    }
  }
}
