import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/core/database/database_manager.dart';
import 'package:lopitalo/core/database/services/clinical_reader.dart';
import 'package:lopitalo/core/notifications/local_notifications.dart';
import '../../../domain/entities/notification_target.dart';

/// Appuis sur les notifications du téléphone, et dossier qu'ils visent.
class NotificationTapsLocalDataSource {
  NotificationTapsLocalDataSource({
    required this.manager,
    required this.reader,
    required this.context,
  });

  final DatabaseManager manager;
  final ClinicalReader reader;
  final ClinicalContext context;
  final _plugin = FlutterLocalNotificationsPlugin();

  Stream<NotificationTarget> watch() {
    StreamSubscription<String>? taps;
    late final StreamController<NotificationTarget> targets;
    void add(String? payload) {
      final target = payload == null
          ? null
          : NotificationTarget.decode(payload);
      if (target != null && !targets.isClosed) targets.add(target);
    }

    targets = StreamController<NotificationTarget>(
      onListen: () async {
        if (!LocalNotifications.supported) return;
        taps = LocalNotifications.taps.listen(add);
        try {
          await LocalNotifications.initialize(_plugin);
          add(await LocalNotifications.launchPayload(_plugin));
        } catch (_) {
          // Sans notifications, l'application démarre normalement.
        }
      },
      onCancel: () => taps?.cancel(),
    );
    return targets.stream;
  }

  Future<bool> open(NotificationTarget target) async {
    final patientId = target.patientId;
    if (patientId == null) return true;
    final admission = await _admission(patientId, target.admissionId);
    if (admission == null) return false;
    // Même règle que les listes : un service que le compte peut voir.
    final units = await reader.careUnits();
    if (!units.any(
      (u) =>
          u.id == admission.unitId &&
          u.establishmentId == admission.establishmentId,
    )) {
      return false;
    }
    final patient = (await reader.stay(admission.id)).patient;
    if (patient.deletedAt != null) return false;
    context.openPatient(patientId, admissionId: admission.id);
    return true;
  }

  /// Séjour visé, sinon le plus récent du patient.
  Future<AdmissionRow?> _admission(String patientId, String? id) {
    final db = manager.db;
    return (db.select(db.admissions)
          ..where(
            (a) =>
                a.deletedAt.isNull() &
                a.patientId.equals(patientId) &
                (id == null ? const Constant(true) : a.id.equals(id)),
          )
          ..orderBy([(a) => OrderingTerm.desc(a.admittedAt)])
          ..limit(1))
        .getSingleOrNull();
  }
}
