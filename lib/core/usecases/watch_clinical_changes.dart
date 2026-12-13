import '../clinical/clinical_context.dart';

/// Annonce les changements qui obligent un bloc à relire ses données
/// (connexion, service affiché, dossier ouvert, nouvelle saisie).
class WatchClinicalChanges {
  const WatchClinicalChanges(this._context);

  final ClinicalContext _context;

  /// Les changements de [kinds] seulement.
  Stream<ClinicalChange> call(Set<ClinicalChange> kinds) =>
      _context.changes.where(kinds.contains);
}
