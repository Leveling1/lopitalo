import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/core/database/database_manager.dart';
import 'package:lopitalo/core/database/local_writer.dart';

/// Tâches à heure fixe (`reminders`) partagées par plusieurs écrans :
/// transmissions, accueil, alertes.
class CareTaskStore {
  CareTaskStore(this._manager, this._writer);

  final DatabaseManager _manager;
  final LocalWriter _writer;

  AppDatabase get _db => _manager.db;

  /// Coche (ou décoche) une tâche. Une tâche répétée cochée crée la
  /// suivante, à la prochaine heure prévue après [now].
  Future<void> setDone(
    String taskId, {
    required bool done,
    required String accountId,
    required DateTime now,
  }) async {
    final task = await (_db.select(
      _db.reminders,
    )..where((r) => r.id.equals(taskId))).getSingle();
    await _writer.transaction(() async {
      await _writer.update('reminders', taskId, {
        'done_at': done ? now.toUtc() : null,
        'done_by': done ? accountId : null,
      });
      final every = task.repeatMin;
      if (!done || task.doneAt != null || every == null || every <= 0) return;
      var next = task.dueAt.add(Duration(minutes: every));
      while (!next.isAfter(now)) {
        next = next.add(Duration(minutes: every));
      }
      await _writer.insert('reminders', {
        'patient_id': task.patientId,
        'admission_id': task.admissionId,
        'title': task.title,
        'due_at': next.toUtc(),
        'repeat_min': every,
        'recipient_kind': task.recipientKind,
        'recipient_account_id': task.recipientAccountId,
        'recipient_role_id': task.recipientRoleId,
      });
    });
  }
}
