import 'package:equatable/equatable.dart';

/// Une rubrique a un code stable, indépendant de son libellé.
class ClinicalSection extends Equatable {
  const ClinicalSection(this.code, this.label);

  static const subjective = ClinicalSection(
    'clinical_subjective',
    'Signes subjectifs / plaintes du patient',
  );
  static const diagnosis = ClinicalSection(
    'clinical_diagnosis',
    'Diagnostic / indication',
  );
  static const treatment = ClinicalSection(
    'clinical_treatment',
    'Recommandations quotidiennes / traitements',
  );
  static const monitoring = ClinicalSection(
    'clinical_monitoring',
    'Surveillance / résultats à suivre',
  );
  static const priority = ClinicalSection(
    'clinical_priority',
    'Statut du patient',
  );
  static const rubrics = [subjective, diagnosis, treatment, monitoring];
  static const values = [...rubrics, priority];

  final String code, label;

  @override
  List<Object?> get props => [code, label];
}

/// Ajout conservé dans l'historique du séjour.
class ClinicalEntry extends Equatable {
  const ClinicalEntry({
    required this.section,
    required this.content,
    required this.meta,
    this.id = '',
    this.sheetId = '',
    this.date = '',
    this.before,
  });
  final String id;
  final String sheetId;
  final String date;
  final String? before;
  final ClinicalSection section;
  final String content;
  final String meta;

  @override
  List<Object?> get props => [
    id,
    sheetId,
    date,
    section,
    content,
    meta,
    before,
  ];
}

/// Une saisie peut ne renseigner qu'une partie des rubriques.
class ClinicalFollowupInput extends Equatable {
  ClinicalFollowupInput(
    this.admissionId,
    Map<ClinicalSection, String> values, {
    this.priorityId,
    this.editEntryId,
  }) : values = Map.unmodifiable(values);
  final String admissionId;
  final String? priorityId;
  final String? editEntryId;
  final Map<ClinicalSection, String> values;

  @override
  bool? get stringify => false;
  @override
  List<Object?> get props => [admissionId, values, priorityId, editEntryId];
}

/// Une fiche rassemble les rubriques saisies ensemble.
class ClinicalFollowupSheetData extends Equatable {
  const ClinicalFollowupSheetData(this.id, this.date, this.entries);
  final String id;
  final String date;
  final List<ClinicalEntry> entries;
  @override
  List<Object?> get props => [id, date, entries];
}
