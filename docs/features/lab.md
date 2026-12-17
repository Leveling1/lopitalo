# Feature `lab`

*Code : `lib/features/lab/` · Index : [README.md](README.md) · Règles de code : [AGENTS.md](../../AGENTS.md)*

**Rôle** : faire le lien entre les services de soins et le **laboratoire**.

**Ce qu'elle fait**

*Côté service de soins*
- **Demander un ou plusieurs examens** en saisie libre pour un patient : chaque champ renseigné fait apparaître un nouveau champ vide. Les champs vides sont ignorés à l’envoi. Les demandes peuvent être marquées **urgentes**.
- Suivre l'état de chaque demande : demandé, **reçu par le labo**, résultat disponible.
- **Examens en attente** : liste des examens du service qui n'ont pas encore de résultat.

*Côté laboratoire*
- **File des demandes** de tous les services, **urgentes en premier**.
- Marquer une demande comme reçue.
- **Saisir le résultat en texte libre**. Tout compte disposant de `lab.result.write` peut le faire, depuis la file ou en cliquant sur une demande en cours du dossier patient.

*Automatiquement*
- Le centre `alerts` calcule les examens urgents non reçus ; le délai de rappel est paramétré mais aucune alarme système toutes les 10 minutes n’est encore déclenchée.
- Une réponse déclenche une notification système générique sur l’appareil du demandeur connecté (si les notifications sont autorisées). Les réponses synchronisées sont détectées à leur arrivée et chaque résultat est notifié une seule fois par compte et appareil. Sans réseau, la notification d’un autre appareil attend la synchronisation.
- Les résultats récents restent dans les alertes du service ; les réponses aux demandes du compte connecté restent accessibles jusqu’à leur traitement, même après 24 heures.

**Écrans** : demande d'examen, examens d'un patient (onglet de la fiche patient), examens en attente du service, file du laboratoire, saisie d'un résultat.

**Données** : `LabData`, `LabRequest`, `CatalogExam`, `ExamTrack` et `ResultParam` ; tables de demandes, événements de réception, résultats et valeurs.

**Use cases présents** : `GetLabData`, `RequestExams`, `ReceiveSample`, `RecordLabResult`, `SearchExamCatalog`.

**Qui peut s'en servir** : MD, MCS, Superviseur, Médecin, Médecin interne pour demander. **Laborantin** pour la file et les résultats.

**Dépend de** : `patients`. **Utilisée par** : `ward` (badge), `handover`, `alerts`.

Les noms saisis sont conservés dans des types d’examens textuels, créés ou réutilisés dans la transaction locale de la demande. Aucun choix dans le catalogue n’est demandé à l’utilisateur. Le schéma et les opérations de synchronisation existants sont conservés. Les résultats libres sont stockés dans `exam_results.conclusion` ; les valeurs structurées et leurs historiques déjà enregistrés restent consultables.

Les lectures et écritures utilisent SQLite et `LocalWriter`. Le bloc gère les champs successifs, et les use cases vérifient les permissions et refusent une demande ou une réponse vide. Le bouton « Marquer reçu » reste affiché près de « Valider le résultat » tant que la réception n’est pas faite. L’accueil labo peut fournir `ClinicalContext.examRequestId` pour ouvrir directement la demande choisie ; une demande explicite périmée ne déclenche aucun remplacement automatique.

Le centre `alerts` écoute les changements de session et de données pour détecter les résultats destinés au demandeur. Une réception de synchronisation déclenche le même contrôle qu’une écriture locale. La table locale `notifications` conserve les reçus pour éviter les doublons après redémarrage. La notification système ne contient aucune donnée clinique et invite à ouvrir Lopitalo. Le contrôle fonctionne pendant l’exécution de l’application et à sa prochaine ouverture ; aucun service de push ne réveille une application arrêtée.

## Laboratoire destinataire et patient sorti

Une demande désigne le laboratoire (`performing_unit_id`) quand un seul service
réunit les comptes qui ont `lab.result.write` ; sinon elle reste ouverte à tout
laboratoire. La comparaison des noms d'examens ignore la casse et les accents
(faite en Dart, `lower()` de SQLite ignorant les accents). Aucune demande n'est
acceptée pour un séjour terminé (« Ce patient n'est plus hospitalisé. »).
« Marquer reçu » dans les rappels n'apparaît qu'avec `AppAction.enterLabResult`.
