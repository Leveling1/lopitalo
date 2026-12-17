import 'package:drift/drift.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/clinical/service_field.dart';
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/core/database/database_manager.dart';
import 'package:lopitalo/core/database/local_writer.dart';
import 'package:lopitalo/core/database/services/service_field_store.dart';
import 'package:lopitalo/core/database/services/surveillance_profile_store.dart';
import 'package:lopitalo/features/patients/domain/entities/service_followup_fields.dart';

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

  ServiceFieldStore get _fields => ServiceFieldStore(manager.db, writer);

  Future<List<SettingsService>> read({bool withFields = false}) async {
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
    final parameters = withFields && rows.any((u) => u.kind == 'care')
        ? await _fields.vitalParameters(current.value.establishmentId)
        : const <VitalParameterRow>[];
    return [
      for (final u in rows)
        SettingsService(
          id: u.id,
          name: u.name,
          shortName: u.shortName ?? '',
          kind: u.kind,
          fields: withFields && u.kind == 'care'
              ? {
                  ServiceFieldKind.vital: await _fields.vitalFields(
                    u,
                    parameters,
                  ),
                  ServiceFieldKind.followup: await _followupFields(u),
                }
              : const {},
        ),
    ];
  }

  Future<List<ServiceField>> _followupFields(UnitRow service) async =>
      serviceFollowupFields(
        await _fields.overrides(
          service.id,
          service.establishmentId,
          ServiceFieldKind.followup,
        ),
      );

  Future<void> saveField(SettingsServiceFieldEdit edit) async {
    final db = manager.db;
    await writer.transaction(() async {
      final service =
          await (db.select(db.units)..where(
                (u) =>
                    u.id.equals(edit.serviceId) &
                    u.establishmentId.equals(current.value.establishmentId) &
                    u.kind.equals('care') &
                    u.archivedAt.isNull() &
                    u.deletedAt.isNull(),
              ))
              .getSingleOrNull();
      if (service == null) {
        throw const SettingsActionException('Service de soins introuvable.');
      }
      final vital = edit.kind == ServiceFieldKind.vital;
      final parameters = vital
          ? await _fields.vitalParameters(service.establishmentId)
          : const <VitalParameterRow>[];
      final fields = vital
          ? await _fields.vitalFields(service, parameters)
          : await _followupFields(service);
      final input = edit.field;
      final label = input.label.trim();
      final existing = fields.where((f) => f.code == input.code).firstOrNull;
      if (input.code.isNotEmpty && existing == null) {
        throw const SettingsActionException(
          'Champ introuvable dans ce service.',
        );
      }
      if (input.enabled &&
          fields.any(
            (f) =>
                f.enabled &&
                f.code != input.code &&
                f.label.toLowerCase() == label.toLowerCase(),
          )) {
        throw const SettingsActionException(
          'Un champ porte déjà ce nom dans ce service.',
        );
      }
      final code =
          existing?.code ??
          (vital
                  ? ServiceField.customVitalPrefix
                  : ServiceField.customFollowupPrefix) +
              LocalWriter.newId();
      var measurementCode = existing?.measurementCode;
      if (vital && existing == null) {
        final unit = (edit.measurementUnit ?? input.unit).trim();
        await writer.insert('vital_parameters', {
          'code': code,
          'name': label,
          'unit': unit.isEmpty ? null : unit,
          'value_type': 'number',
          'decimals': input.decimals,
        });
      } else if (vital) {
        final base = parameters.firstWhere((p) => p.code == code);
        final unit = edit.measurementUnit?.trim();
        if (unit != null && unit != existing!.unit) {
          if (!existing.canEditUnit) {
            throw const SettingsActionException(
              'L’unité de cette échelle est fixe.',
            );
          }
          measurementCode = await _fields.measurementVersion(
            service,
            base,
            unit,
          );
        }
        if (code.startsWith(ServiceField.customVitalPrefix) &&
            existing!.label != label) {
          await writer.update('vital_parameters', base.id, {'name': label});
        }
      }
      await _fields.save(
        service,
        edit.kind,
        ServiceField(
          code: code,
          label: label,
          enabled: input.enabled,
          measurementCode: measurementCode,
        ),
      );
    });
    context.notify(ClinicalChange.data);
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
