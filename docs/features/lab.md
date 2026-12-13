# Feature `lab`

*Code : `lib/features/lab/` · Index : [README.md](README.md) · Règles de code : [AGENTS.md](../../AGENTS.md)*

**Rôle** : faire le lien entre les services de soins et le **laboratoire**.

**Ce qu'elle fait**

*Côté service de soins*
- **Demander un ou plusieurs examens** pour un patient, et les marquer **urgents** si besoin.
- Suivre l'état de chaque demande : demandé, **reçu par le labo**, résultat disponible.
- **Examens en attente** : liste des examens du service qui n'ont pas encore de résultat.

*Côté laboratoire*
- **File des demandes** de tous les services, **urgentes en premier**.
- Marquer une demande comme reçue.
- **Saisir le résultat**. Seul un laborantin peut le faire.

*Automatiquement*
- Le centre `alerts` calcule les examens urgents non reçus ; le délai de rappel est paramétré mais aucune alarme système toutes les 10 minutes n’est encore déclenchée.
- Les résultats récents sont visibles dans les alertes calculées du service, sans notification système.

**Écrans** : demande d'examen, examens d'un patient (onglet de la fiche patient), examens en attente du service, file du laboratoire, saisie d'un résultat.

**Données** : `LabData`, `LabRequest`, `CatalogExam`, `ExamTrack` et `ResultParam` ; tables de demandes, événements de réception, résultats et valeurs.

**Use cases présents** : `GetLabData`, `RequestExams`, `ReceiveSample`, `RecordLabResult`, `SearchExamCatalog`.

**Qui peut s'en servir** : MD, MCS, Superviseur, Médecin, Médecin interne pour demander. **Laborantin** pour la file et les résultats.

**Dépend de** : `patients`. **Utilisée par** : `ward` (badge), `handover`, `alerts`.

Le catalogue local définit les paramètres : les résultats numériques et textuels sont écrits dans `exam_results` et `exam_result_values`, avec historique des valeurs. Le lien éventuel vers un paramètre vital existe dans le schéma ; il ne garantit pas une recopie automatique dans les relevés du service.

Les lectures et écritures utilisent SQLite et `LocalWriter`. La recherche du catalogue est faite dans le bloc après 300 ms, conserve les choix par identifiant et repart vide à chaque ouverture. Le bouton « Marquer reçu » est affiché près de « Valider le résultat » tant que la réception n’est pas faite. L’accueil labo peut fournir `ClinicalContext.examRequestId` pour ouvrir directement la demande choisie ; une demande explicite périmée ne déclenche aucun remplacement automatique.
