import 'package:drift/drift.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/database/database_manager.dart';
import 'package:lopitalo/core/database/local_writer.dart';
import 'package:lopitalo/core/database/services/surveillance_profile_store.dart';
import '../../../domain/entities/settings_data.dart';
import 'settings_local_datasource.dart';

/// Organisation locale, journalisée pour la synchronisation ultérieure.
class SettingsServicesStore {
  const SettingsServicesStore({
    required this.manager,
    required this.writer,
    required this.current,
    required this.context,
  });
  final DatabaseManager manager;
  final LocalWriter writer;
  final CurrentAccountHolder current;
  final ClinicalContext context;

  Future<List<SettingsService>> read() async {
    final db = manager.db;
    final rows =
        await (db.select(db.units)
              ..where(
                (u) =>
                    u.establishmentId.equals(current.value.establishmentId) &
                    u.deletedAt.isNull() &
                    u.archivedAt.isNull() &
                    u.kind.isIn(['care', 'technical']),
              )
              ..orderBy([
                (u) => OrderingTerm.asc(u.sortOrder),
                (u) => OrderingTerm.asc(u.id),
              ]))
            .get();
    return [
      for (final u in rows)
        SettingsService(
          id: u.id,
          name: u.name,
          shortName: u.shortName ?? '',
          kind: u.kind,
        ),
    ];
  }

  Future<void> save(SettingsService service) async {
    final db = manager.db;
    await writer.transaction(() async {
      final services = await read();
      final existing = services.where((s) => s.id == service.id).firstOrNull;
      if (service.id.isNotEmpty && existing == null) {
        throw const SettingsActionException('Service introuvable.');
      }
      if (existing != null && service.kind != existing.kind) {
        throw const SettingsActionException(
          'Le type du service ne peut pas être modifié.',
        );
      }
      final name = service.name.trim();
      if (services.any(
        (s) => s.id != service.id && s.name.toLowerCase() == name.toLowerCase(),
      )) {
        throw const SettingsActionException('Un service porte déjà ce nom.');
      }
      final values = <String, Object?>{
        'name': name,
        'short_name': service.shortName.trim().isEmpty
            ? name
            : service.shortName.trim(),
      };
      if (existing != null) {
        await writer.update('units', existing.id, values);
      } else {
        final id = await writer.insert('units', {
          ...values,
          'kind': service.kind,
          'sort_order': services.length,
        });
        if (service.kind == 'care') {
          final unit = await (db.select(
            db.units,
          )..where((u) => u.id.equals(id))).getSingle();
          await SurveillanceProfileStore(db, writer).forUnit(unit);
        }
      }
    });
    context.notify(ClinicalChange.access);
    context.notify(ClinicalChange.data);
  }
}
