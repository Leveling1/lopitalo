# Feature `patients`

*Code : `lib/features/patients/` · Index : [README.md](README.md) · Règles : [AGENTS.md](../../AGENTS.md)*

**Rôle** : admettre les patients, lire leur dossier, marquer leur passage et terminer leur séjour, depuis SQLite.

**Admission actuelle** : nom, prénom, sexe, âge, téléphone de contact facultatif, antécédent libre, motif, priorité et durée prévue du séjour. Le formulaire valide les noms, le sexe, un âge entier de 0 à 130 ans et le motif. Le datasource choisit un lit libre du service (ou celui proposé sur le plan), fixe la date à maintenant et le médecin responsable au compte connecté. La date de sortie prévue découle de la durée choisie. Il crée patient, éventuel antécédent, admission et affectation du lit dans une transaction `LocalWriter`.

La priorité vient du catalogue de l'établissement ; le délai « non vu » se lit dans le séjour ou sa priorité. Le formulaire actuel n'édite pas directement un délai personnalisé, un diagnostic ou une intervention. La modification générale du séjour et le transfert de service n'ont pas de use case dédié dans cette feature.

**Fiche et listes** : la page Patients propose « Hospitalisés » et « Sortis » (séjours archivés), avec un filtre par service et tous les services accessibles par défaut. Ce filtre reste local à la liste, se conserve après relecture et ne change pas le service actif des autres écrans. Le menu du compte ne propose plus « Service affiché ». Les filtres restent disponibles même sans résultat. La feature conserve aussi les archives, la recherche et le dossier sélectionné, avec des liens vers constantes, examens, transmissions et historique. Le numéro `P-<appareil>-NNNN` est signalé comme provisoire tant que le serveur n'attribue pas le définitif. Les états sans dossier demandent d'ouvrir d'abord un patient.

**Actions** :

- « Vu » ajoute une note `clinical_notes` de type `seen`, prise en compte par les alertes.
- La sortie écrit sa date, son auteur, son résumé et le statut choisi dans `admissions`. Les lectures d'occupation ne comptent plus ce séjour ; les archives le conservent.
- Le changement de lit passe par la feature `ward`, avec contrôle du lit libre.

`openFile` conserve patient et séjour dans `ClinicalContext`. Il cherche une trace `file` du même compte et patient pendant `security.access_log_merge_min` (30 min), puis appelle `LocalWriter.logAccess` si nécessaire. Les changements d'onglet ne créent pas encore de trace dédiée.

**Données** : `PatientsData`, `PatientFile`, `PatientRow`, `ArchivedStay`, `AdmissionDraft`, `NewAdmission` ; tables `patients`, `medical_history`, `admissions`, `bed_assignments` et `clinical_notes`.

**Use cases présents** : `GetPatientsData`, `OpenPatientFile`, `AdmitPatient`, `MarkPatientSeen`, `DischargePatient`, `SearchPatients`, `ValidateAdmissionStep`.

**Accès** : permissions et périmètre du compte, notamment `patient.read`, `patient.admit` et `care.write` selon l'action. Les noms de rôles ne déterminent pas les droits.

**Écarts aux maquettes** : puce « Date » retirée et médecin responsable non éditable. Leur mention ici ne vaut pas validation visuelle ; voir le [suivi](../reste-a-faire-hors-ligne.md).

## Suivi clinique

La fiche patient propose un onglet « Suivi clinique » sur téléphone, tablette et
ordinateur. Il conserve les ajouts datés et leur auteur, du plus récent au plus
ancien, pour le séjour affiché :

- signes subjectifs / plaintes du patient ;
- diagnostic / indication ;
- recommandations quotidiennes / traitements ;
- surveillance / résultats à suivre.

Le bouton « Ajouter » permet de renseigner une ou plusieurs rubriques ; au moins
une doit être non vide. Une rubrique vide ne remplace pas sa dernière valeur.
Le résumé affiche la dernière observation de chaque rubrique renseignée et masque
les rubriques vides. L’ajout est aussi accessible depuis ce résumé.

Les ajouts sont enregistrés hors ligne dans `clinical_notes`, avec les genres
`clinical_subjective`, `clinical_diagnosis`, `clinical_treatment` et
`clinical_monitoring`. Ils passent par `LocalWriter` et son journal de
synchronisation existant, sans migration. Les observations sont rattachées au
séjour et ne se mélangent pas aux transmissions. Le droit `notes.write` est
requis ; les séjours terminés restent consultables sans nouvel ajout.

### Onglets de la liste des patients

- **Suivi** conserve la liste et les filtres des séjours. Les patients hospitalisés
  sont triés par ordre de priorité configuré décroissant, puis par nom et prénom
  (sans distinction de casse ni d'accents français).
- **Transmissions** affiche les tâches et les notes de transmission des séjours
  actifs du même périmètre, regroupées dans cet ordre de patients. Les tâches
  indiquent leur échéance complète et leur état ; les notes indiquent leur date.
  Les tâches privées d'un autre compte, les éléments supprimés et ceux d'un
  ancien séjour sont exclus. Le filtre par service reste disponible.
