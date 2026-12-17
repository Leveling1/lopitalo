/// Vocabulaire du journal, indépendant des services de l'établissement.
abstract final class AuditLabels {
  static const tables = {
    'patients': 'Fiche patient',
    'admissions': 'Séjour',
    'visits': 'Consultation',
    'bed_assignments': 'Affectation de lit',
    'vital_readings': 'Constantes',
    'vital_values': 'Valeur de constante',
    'clinical_notes': 'Transmission',
    'care_plans': 'Plan de soins',
    'care_tasks': 'Tâche',
    'diagnoses': 'Diagnostic',
    'medical_history': 'Antécédent',
    'allergies': 'Allergie',
    'exam_types': 'Type d’examen',
    'exam_requests': 'Demande d’examen',
    'exam_request_events': 'Étape d’examen',
    'exam_results': 'Résultat d’examen',
    'exam_result_values': 'Valeur de résultat',
    'accounts': 'Compte',
    'roles': 'Rôle',
    'account_roles': 'Rôle du compte',
    'role_permissions': 'Permission du rôle',
    'account_units': 'Service du compte',
    'devices': 'Appareil',
    'reminders': 'Rappel',
    'units': 'Service',
    'rooms': 'Salle',
    'beds': 'Lit',
  };

  /// Noms féminins de [tables], pour accorder « ajoutée », « modifiée ».
  static const _feminine = {
    'patients',
    'visits',
    'bed_assignments',
    'vital_values',
    'clinical_notes',
    'care_tasks',
    'allergies',
    'exam_requests',
    'exam_request_events',
    'exam_result_values',
    'role_permissions',
    'rooms',
  };
  // Liste fermée : aucun secret (mot de passe, code, jeton, clé) à afficher.
  static const fields = {
    'last_name': 'Nom',
    'first_name': 'Prénom',
    'reason': 'Motif',
    'priority_level_id': 'Priorité',
    'bed_id': 'Lit',
    'unit_id': 'Service',
    'planned_discharge_at': 'Sortie prévue',
    'discharged_at': 'Sortie',
    'status': 'État',
    'status_id': 'État du séjour',
    'content': 'Contenu',
    'label': 'Libellé',
    'name': 'Nom',
    'title': 'Titre',
    'value_num': 'Valeur',
    'value_num2': 'Deuxième valeur',
    'value_text': 'Valeur',
    'conclusion': 'Conclusion',
    'current_status': 'État de l’examen',
    'event': 'Étape',
    'role_id': 'Rôle',
    'permission_code': 'Permission',
    'revoked_at': 'Révocation',
    'disabled_at': 'Suspension',
  };
  static const contexts = {
    'file': 'Dossier ouvert',
    'vitals': 'Constantes consultées',
    'lab_results': 'Résultats consultés',
    'notes': 'Transmissions consultées',
    'history': 'Historique consulté',
    'export': 'Dossier exporté',
    'print': 'Dossier imprimé',
  };
  static String action(
    String table,
    String action,
    Map<String, Object?> changes,
  ) {
    if (action == 'delete') {
      return 'Suppression · ${tables[table] ?? 'Élément'}';
    }
    if (table == 'admissions') {
      if (action == 'insert') return 'Admission de';
      if (changes.containsKey('discharged_at')) return 'Sortie de';
      if (changes.containsKey('priority_level_id')) return 'Priorité modifiée';
      if (changes.containsKey('planned_discharge_at')) {
        return 'Sortie prévue modifiée';
      }
    }
    if (table == 'accounts') {
      if (action == 'insert') return 'Compte créé';
      if (changes['status'] == 'disabled') return 'Compte suspendu';
      if (changes['status'] == 'active') return 'Compte activé';
    }
    if (table == 'devices') {
      return changes['revoked_at'] != null
          ? 'Appareil révoqué'
          : 'Appareil enrôlé';
    }
    if (table == 'vital_readings' && action == 'insert') {
      return 'Constantes saisies';
    }
    if (table == 'clinical_notes' && action == 'insert') {
      return 'Transmission ajoutée';
    }
    if (table == 'bed_assignments') return 'Changement de lit';
    if (table == 'exam_requests' && action == 'insert') return 'Examen demandé';
    if (table == 'exam_results' && action == 'insert') return 'Résultat saisi';
    final verb = action == 'insert' ? 'ajouté' : 'modifié';
    final ending = table == 'vital_readings'
        ? 'es'
        : _feminine.contains(table)
        ? 'e'
        : '';
    return '${tables[table] ?? 'Élément'} $verb$ending';
  }
}
