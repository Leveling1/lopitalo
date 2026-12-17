import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../clinical/service_field.dart';
import '../app_database.dart';
import '../local_writer.dart';
import 'surveillance_profile_store.dart';

/// Chaque champ a sa propre ligne de réglages pour fusionner les changements
/// de champs différents, même quand ils ont été saisis hors ligne.
class ServiceFieldStore {
  const ServiceFieldStore(this.db, this.writer);

  final AppDatabase db;
  final LocalWriter writer;

  static String _prefix(String unitId, ServiceFieldKind kind) =>
      'clinical.fields.$unitId.${kind.name}.';

  Future<Map<String, ServiceField>> overrides(
    String unitId,
    String establishmentId,
    ServiceFieldKind kind,
  ) async {
    final prefix = _prefix(unitId, kind);
    final rows =
        await (db.select(db.establishmentSettings)
              ..where(
                (s) =>
                    s.establishmentId.equals(establishmentId) &
                    s.deletedAt.isNull() &
                    s.key.like('$prefix%'),
              )
              ..orderBy([(s) => OrderingTerm.asc(s.key)]))
            .get();
    return {
      for (final r in rows)
        r.key.substring(prefix.length): _decode(
          r.key.substring(prefix.length),
          r.valueJson,
        ),
    };
  }

  static ServiceField _decode(String code, String value) {
    final json = jsonDecode(value) as Map<String, dynamic>;
    return ServiceField(
      code: code,
      label: json['label'] as String,
      enabled: json['enabled'] as bool,
      measurementCode: json['measurement_code'] as String?,
    );
  }

  Future<void> save(
    UnitRow service,
    ServiceFieldKind kind,
    ServiceField field,
  ) async {
    final key = '${_prefix(service.id, kind)}${field.code}';
    final row =
        await (db.select(db.establishmentSettings)..where(
              (s) =>
                  s.establishmentId.equals(service.establishmentId) &
                  s.key.equals(key),
            ))
            .getSingleOrNull();
    final value = jsonEncode({
      'label': field.label,
      'enabled': field.enabled,
      'measurement_code': ?field.measurementCode,
    });
    if (row == null) {
      await writer.insert(
        'establishment_settings',
        {'key': key, 'value_json': value},
        id: const Uuid().v5(
          Namespace.url.value,
          '${service.establishmentId}/$key',
        ),
      );
    } else {
      if (row.deletedAt != null) {
        await writer.restore('establishment_settings', row.id);
      }
      await writer.update('establishment_settings', row.id, {
        'value_json': value,
      });
    }
  }

  Future<List<VitalParameterRow>> vitalParameters(
    String establishmentId,
  ) async {
    // Complète les anciens catalogues sans réactiver les champs archivés.
    await writer.transaction(() async {
      final existing = await (db.select(
        db.vitalParameters,
      )..where((p) => p.establishmentId.equals(establishmentId))).get();
      var order = existing.fold<int>(-1, (n, p) => math.max(n, p.sortOrder));
      for (final (code, name, unit, decimals) in const [
        ('diuresis', 'Diurèse', 'mL/h', 0),
        ('height', 'Taille', 'cm', 1),
        ('muac', 'Périmètre brachial', 'cm', 1),
        ('head_circumference', 'Périmètre crânien', 'cm', 1),
      ]) {
        if (existing.any((p) => p.code == code)) continue;
        await writer.insert(
          'vital_parameters',
          {
            'code': code,
            'name': name,
            'short_name': name,
            'unit': unit,
            'value_type': 'number',
            'decimals': decimals,
            'show_chart': true,
            'sort_order': ++order,
          },
          id: const Uuid().v5(
            Namespace.url.value,
            'lopitalo/$establishmentId/vital/$code',
          ),
        );
      }
    });
    return (db.select(db.vitalParameters)
          ..where(
            (p) =>
                p.establishmentId.equals(establishmentId) &
                p.deletedAt.isNull() &
                p.archivedAt.isNull(),
          )
          ..orderBy([
            (p) => OrderingTerm.asc(p.sortOrder),
            (p) => OrderingTerm.asc(p.id),
          ]))
        .get();
  }

  Future<List<ServiceField>> vitalFields(
    UnitRow service,
    List<VitalParameterRow> parameters,
  ) async {
    final profile = await SurveillanceProfileStore(db, writer).forUnit(service);
    final saved = await overrides(
      service.id,
      service.establishmentId,
      ServiceFieldKind.vital,
    );
    final byCode = {for (final p in parameters) p.code: p};
    return [
      for (final code in {...?profile.vitalCodes, ...byCode.keys})
        if (byCode[code] case final p?
            when !ServiceField.isMeasurementVersion(code) &&
                const {'number', 'pair', 'scale'}.contains(p.valueType) &&
                (!code.startsWith(ServiceField.customVitalPrefix) ||
                    saved.containsKey(code)))
          ServiceField(
            code: code,
            label: saved[code]?.label ?? p.name,
            unit: (byCode[saved[code]?.measurementCode] ?? p).unit ?? '',
            decimals: p.decimals,
            measurementCode: saved[code]?.measurementCode,
            canEditUnit: p.valueType != 'scale',
            enabled:
                saved[code]?.enabled ??
                (profile.vitalCodes?.contains(code) ??
                    !code.startsWith(ServiceField.customVitalPrefix)),
          ),
    ];
  }

  /// Une nouvelle unité reçoit un paramètre distinct. Les valeurs existantes
  /// gardent leur paramètre et ses normes, même sur les appareils hors ligne.
  Future<String?> measurementVersion(
    UnitRow service,
    VitalParameterRow base,
    String unit,
  ) async {
    if ((base.unit ?? '') == unit) return null;
    final id = const Uuid().v5(
      Namespace.url.value,
      jsonEncode([service.establishmentId, service.id, base.code, unit]),
    );
    final code = ServiceField.versionCode(base.code, id);
    final existing = await (db.select(
      db.vitalParameters,
    )..where((p) => p.id.equals(id))).getSingleOrNull();
    if (existing == null) {
      await writer.insert('vital_parameters', {
        'code': code,
        'name': base.name,
        'short_name': base.shortName,
        'unit': unit.isEmpty ? null : unit,
        'value_type': base.valueType,
        'decimals': base.decimals,
        'show_chart': base.showChart,
        'sort_order': base.sortOrder,
      }, id: id);
    }
    return code;
  }
}
