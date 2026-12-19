import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/core/database/database_manager.dart';
import 'package:lopitalo/core/database/services/clinical_reader.dart';
import '../../../domain/entities/notification_target.dart';
import 'unseen_notification_gateway.dart';

class UnseenNotificationsLocalDataSource {
  UnseenNotificationsLocalDataSource({
    required this.manager,
    required this.current,
    required this.reader,
    required this.gateway,
    DateTime Function()? now,
  }) : now = now ?? DateTime.now;
  final DatabaseManager manager;
  final CurrentAccountHolder current;
  final ClinicalReader reader;
  final UnseenNotificationGateway gateway;
  final DateTime Function() now;
  static const kind = 'unseen_patient';
  bool _wasOpen = false;

  Future<void> reconcile() async {
    if (!manager.isOpen) {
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
      if (session?.accountId != null) return;
      for (final row in saved) {
        await _cancel(db, row.osId);
      }
      return;
    }
    final rules =
        await (db.select(db.alertRules)..where(
              (r) =>
                  r.establishmentId.equals(account.establishmentId) &
                  r.alertType.equals('unseen') &
                  r.deletedAt.isNull(),
            ))
            .get();
    final desired = <String, DateTime>{};
    final intervals = <String, Duration>{};
    final payloads = <String, String>{};
    final instant = now().toUtc();
    if (account.can('patient.read') && !rules.any((r) => !r.enabled)) {
      for (final unit in await reader.careUnits()) {
        if (unit.establishmentId != account.establishmentId) continue;
        for (final stay in await reader.openStays(unit.id)) {
          if (stay.patient.deletedAt != null ||
              stay.admission.establishmentId != account.establishmentId) {
            continue;
          }
          final delay = stay.unseenDelayMin;
          if (delay == null || delay <= 0 || stay.priority?.deletedAt != null) {
            continue;
          }
          final since = (stay.lastSeenAt ?? stay.admission.admittedAt).toUtc();
          final interval = Duration(minutes: delay);
          final token = jsonEncode([
            account.accountId,
            stay.admission.id,
            stay.admission.priorityLevelId,
            since.millisecondsSinceEpoch,
            delay,
          ]);
          desired[token] = since.add(interval);
          intervals[token] = interval;
          payloads[token] = NotificationTarget.patient(
            accountId: account.accountId,
            patientId: stay.patient.id,
            admissionId: stay.admission.id,
          ).encode();
        }
      }
    }
    if (desired.isEmpty) {
      for (final row in saved) {
        await _cancel(db, row.osId);
      }
      return;
    }
    if (!await gateway.prepare()) {
      for (final row in saved) {
        await _cancel(db, row.osId);
      }
      return;
    }
    final system = gateway;
    if (system is SystemUnseenNotificationGateway) {
      final revision = system.scheduleRevision;
      final dates = {...desired};
      final durations = {...intervals};
      final targets = {...payloads};
      desired.clear();
      intervals.clear();
      payloads.clear();
      for (final entry in dates.entries) {
        final key = jsonEncode([entry.key, revision]);
        desired[key] = entry.value;
        intervals[key] = durations[entry.key]!;
        payloads[key] = targets[entry.key]!;
      }
    }
    for (final row in saved) {
      if (!desired.containsKey(row.refId)) await _cancel(db, row.osId);
    }
    // Allocation persistée sans hachage : aucune collision entre deux séjours.
    final used = {
      for (final row in await db.select(db.scheduledNotifications).get())
        row.osId,
    };
    final byRef = {for (final row in saved) row.refId: row};
    final entries = desired.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    for (final entry in entries) {
      final existing = byRef[entry.key];
      if (existing != null) {
        if (system is! SystemUnseenNotificationGateway ||
            system.hasSchedule(existing.osId)) {
          continue;
        }
        // Une alarme retirée par le système doit pouvoir être restaurée.
        await _cancel(db, existing.osId);
        used.remove(existing.osId);
      }
      var id = SystemUnseenNotificationGateway.firstId;
      while (used.contains(id)) {
        id++;
      }
      if (id > SystemUnseenNotificationGateway.lastId) {
        throw StateError('Trop de rappels');
      }
      used.add(id);
      // Un seuil déjà dépassé déclenche une fois, sans rejouer les rappels passés.
      final first = entry.value.isAfter(instant)
          ? entry.value
          : instant.add(const Duration(seconds: 1));
      await gateway.schedule(
        id,
        first,
        intervals[entry.key]!,
        payload: payloads[entry.key]!,
      );
      await db
          .into(db.scheduledNotifications)
          .insertOnConflictUpdate(
            ScheduledNotificationsCompanion.insert(
              osId: Value(id),
              kind: kind,
              refId: entry.key,
              fireAt: first,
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
