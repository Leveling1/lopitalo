# Feature `patients`

*Code : `lib/features/patients/` · Index : [README.md](README.md) · Règles : [AGENTS.md](../../AGENTS.md)*

**Rôle** : admettre les patients, lire leur dossier, marquer leur passage et terminer leur séjour, depuis SQLite.

**Admission actuelle** : choix du service autorisé, nom, prénom, sexe, âge, téléphone de contact facultatif, antécédent libre, motif et priorité. Les lits disponibles appartiennent au service choisi ; ils sont regroupés par salle et triés naturellement (2 avant 10, A2 avant A10). Le lit touché sur le plan est présélectionné, identifié par son identifiant même si plusieurs salles partagent le même numéro. Le formulaire valide les noms, le sexe, un âge entier de 0 à 130 ans et le motif. La sortie prévue est facultative, vide par défaut, choisie dans un calendrier et effaçable ; une date passée est refusée. Sans date prévue ou pour un séjour d’un seul jour, la fiche affiche les dates en texte au lieu d’une frise. Le datasource fixe l'admission à maintenant et le médecin responsable au compte connecté. Il crée patient, éventuel antécédent, admission et affectation du lit dans une transaction `LocalWriter`.

La priorité vient du catalogue de l'établissement ; le délai « non vu » se lit dans le séjour ou sa priorité. Le formulaire actuel n'édite pas directement un délai personnalisé, un diagnostic ou une intervention. Le transfert de service ne dispose pas de use case dédié dans cette feature.

**Fiche et listes** : la page Patients propose « Hospitalisés » et « Sortis » (séjours archivés), avec un filtre par service et tous les services accessibles par défaut. Ce filtre reste local à la liste, se conserve après relecture et ne change pas le service actif des autres écrans. Le menu du compte ne propose plus « Service affiché ». Les filtres restent disponibles même sans résultat. La feature conserve aussi les archives, la recherche et le dossier sélectionné, avec des liens vers constantes, examens, transmissions et historique. Le numéro `P-<appareil>-NNNN` est signalé comme provisoire tant que le serveur n'attribue pas le définitif. Les états sans dossier demandent d'ouvrir d'abord un patient.

La fiche propose « Résumé », « Constantes », « Suivi clinique », « Examens »,
« Notes », puis « Historique » avec le droit de consulter le journal. Le bouton
fixé en bas suit l’onglet : nouveau relevé, ajout de suivi clinique, demande
d’examen ou création de note. Il n’apparaît qu’avec le droit d’ajout correspondant,
jamais dans l’historique ni pour un séjour terminé. La création de note ouvre
directement le formulaire de transmission en mode note. Dans l’historique du
dossier, la puce active distingue les modifications des consultations.

**Actions** :

- Le délai « Non vu depuis » repart du dernier suivi clinique (statut compris) ou relevé de constantes depuis l’admission. Sans saisie, il part de l’admission. Les boutons « Vu » sont retirés ; les anciennes notes `seen` et les transmissions ne réinitialisent pas ce délai.
- La sortie écrit sa date, son auteur, son résumé et le statut choisi dans `admissions`. Les lectures d'occupation ne comptent plus ce séjour ; les archives le conservent.
- Le changement de lit passe par la feature `ward`, avec contrôle du lit libre.

`openFile` conserve patient et séjour dans `ClinicalContext`. Il cherche une trace `file` du même compte et patient pendant `security.access_log_merge_min` (30 min), puis appelle `LocalWriter.logAccess` si nécessaire. Les changements d'onglet ne créent pas encore de trace dédiée.

**Données** : `PatientsData`, `PatientFile`, `PatientRow`, `ArchivedStay`, `AdmissionDraft`, `NewAdmission` ; tables `patients`, `medical_history`, `admissions`, `bed_assignments` et `clinical_notes`.

**Use cases présents** : `GetPatientsData`, `OpenPatientFile`, `AdmitPatient`, `MarkPatientSeen`, `DischargePatient`, `SearchPatients`, `ValidateAdmissionStep`.

**Accès** : permissions et périmètre du compte, notamment `patient.read`, `patient.admit` et `care.write` selon l'action. Les noms de rôles ne déterminent pas les droits.

**Écarts aux maquettes** : médecin responsable non éditable. Leur mention ici ne vaut pas validation visuelle ; voir le [suivi](../reste-a-faire-hors-ligne.md).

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


### Modification du dossier et du statut

L’onglet « Suivi clinique » se trouve immédiatement après « Constantes ».
Le menu à trois points propose « Modifier le statut ». Cette action ouvre une
feuille dédiée, préremplie avec le statut actuel, pour choisir parmi les priorités
configurées de l’établissement puis valider la modification. Annuler ne change
rien ; le formulaire de suivi clinique contient seulement les observations.
Le changement met à jour la priorité du séjour et ajoute une trace datée avec
auteur dans le suivi (`clinical_priority`), dans une transaction locale.
Une priorité inchangée ne crée pas de trace supplémentaire.

Le menu de la fiche propose « Modifier le patient » aux comptes disposant de
`patient.admit`. Le formulaire préremplit nom, prénom, sexe, âge, téléphone du
proche et motif d’hospitalisation. Le use case `UpdatePatient` valide ces champs
avant de corriger le patient et son séjour dans une transaction `LocalWriter`.
Une date de naissance existante est conservée si l’âge n’est pas modifié.
Les dossiers et séjours gardent leurs identifiants, leurs liens et leur historique.

Le changement de priorité depuis le menu demande `notes.write` et
`patient.admit`. Les séjours terminés ou hors périmètre ne sont pas modifiables.
Aucune migration ni dépendance supplémentaire.

### Admission pédiatrique

Un service dont le profil active `pediatric_admission` affiche en plus : date de
naissance exacte, parent/accompagnant, téléphone de l’accompagnant, terme de
naissance (SA), poids de naissance (kg), alimentation/allaitement, statut vaccinal
et état nutritionnel/observations. Le sexe peut rester « Non renseigné ». Une date
de naissance remplace l’âge en années ; si elle est inconnue, l’âge reste utilisable.
Les données de naissance numériques sont facultatives, positives et acceptent la
virgule décimale. Une date future est refusée.

La date exacte et le contact utilisent les colonnes existantes de `patients`.
Les cinq autres rubriques sont structurées dans `custom_fields` (cible `patient`,
clés `pediatric.*`, association au service) et `custom_field_values`. Toute
l’admission est enregistrée dans la transaction locale existante et le journal de
synchronisation. Le résumé du dossier affiche les informations renseignées, y
compris après transfert ou sortie. Aucun changement du schéma n’est nécessaire.


### Fiches de suivi clinique et corrections

Chaque saisie crée une fiche datée regroupant ses rubriques dans un seul bloc.
L’onglet présente les fiches de la plus récente à la plus ancienne ; toucher la
date ouvre les rubriques. Une rubrique déjà renseignée affiche « Avant » puis
« Après » dans les fiches suivantes. La première valeur reste affichée seule.
Le résumé regroupe uniquement la dernière valeur de chaque rubrique renseignée.

Le bouton crayon corrige une rubrique textuelle de la fiche, avec les mêmes droits
`notes.write`, restrictions de périmètre et de séjour ouvert que l’ajout. La fiche
et sa date initiale sont conservées ; la date et l’auteur de la correction sont
indiqués. Corriger une ancienne fiche ne remplace pas la valeur d’une fiche plus
récente. Le statut continue à se changer depuis le formulaire d’ajout.

Les lignes `clinical_notes` restent immuables : une enveloppe JSON versionnée
(`clinical_followup: 1`, `sheet`, `text`, `target` facultatif) dans `content`
identifie la fiche et, pour une correction, la ligne d’origine. Les `kind`
existants sont conservés. Toutes les écritures passent par `LocalWriter` et son
journal signé ; les corrections sont partagées par la synchronisation existante.
En cas de corrections concurrentes du même champ, la plus grande horloge HLC
l’emporte (identifiant comme départage), quel que soit l’ordre de réception.
Les corrections de rubriques différentes restent indépendantes.

Les anciennes notes en texte brut sont regroupées par date de saisie et auteur,
sans migration, et peuvent être corrigées. Tous les téléphones doivent utiliser
une version comprenant cette enveloppe pour afficher les nouvelles fiches et
leurs corrections correctement. Aucune modification du schéma ni dépendance.

## Après une sortie

La sortie ne ferme plus le dossier ouvert : la fiche reste celle du patient
sorti, en lecture (« Séjour du … au … »), au lieu d'afficher un autre patient.
Relevés, demandes d'examens, notes et tâches sont refusés pour un séjour terminé,
dans leurs datasources (« Ce patient n'est plus hospitalisé. »).
