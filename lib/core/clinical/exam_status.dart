/// Étapes d'une demande d'examen (`exam_request_events.event`), dans l'ordre.
enum ExamStatus {
  requested('Demandé'),
  delivered('Échantillon déposé'),
  received('Reçu au labo'),
  sampled('Prélevé'),
  resultEntered('Résultat disponible'),
  cancelled('Annulé');

  const ExamStatus(this.label);

  /// Libellé affiché.
  final String label;

  /// Code enregistré (`result_entered`…).
  String get code => switch (this) {
    resultEntered => 'result_entered',
    _ => name,
  };

  /// La demande attend encore le laboratoire.
  bool get isOpen => this != resultEntered && this != cancelled;

  static ExamStatus fromCode(String code) =>
      values.firstWhere((s) => s.code == code, orElse: () => requested);
}
