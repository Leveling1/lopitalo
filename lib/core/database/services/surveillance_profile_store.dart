import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import '../../clinical/surveillance_profile.dart';
import '../app_database.dart';
import '../local_writer.dart';

/// Configuration synchronisée par identifiant d'unité, conservée au renommage.
class SurveillanceProfileStore {
  const SurveillanceProfileStore(this.db, this.writer);
  final AppDatabase db;
  final LocalWriter writer;

  Future<SurveillanceProfile> forUnit(UnitRow? unit) async {
    if (unit == null) return const SurveillanceProfile();
    return writer.transaction(() async {
      final key = 'clinical.surveillance.${unit.id}';
      final setting =
          await (db.select(db.establishmentSettings)
                ..where((s) => s.key.equals(key) & s.deletedAt.isNull()))
              .getSingleOrNull();
      if (setting != null) {
        final json = jsonDecode(setting.valueJson) as Map<String, dynamic>;
        return SurveillanceProfile(
          vitalCodes: (json['vital_codes'] as List?)?.cast<String>(),
          pediatricAdmission: json['pediatric_admission'] == true,
        );
      }
      // Amorçage des unités déjà installées d'après les noms du modèle HGR.
      // Après cette première association, seul l'identifiant de l'unité compte.
      final profile = switch (unit.name.trim().toLowerCase()) {
        'chirurgie' || 'gynéco-obstétrique' => SurveillanceProfile.surgery,
        'médecine interne' => SurveillanceProfile.internalMedicine,
        'pédiatrie' => SurveillanceProfile.pediatrics,
        _ => const SurveillanceProfile(),
      };
      await writer.insert(
        'establishment_settings',
        {
          'key': key,
          'value_json': jsonEncode({
            'vital_codes': profile.vitalCodes,
            'pediatric_admission': profile.pediatricAdmission,
          }),
        },
        id: const Uuid().v5(
          Namespace.url.value,
          '${unit.establishmentId}/$key',
        ),
      );
      return profile;
    });
  }
}
