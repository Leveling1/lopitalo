# Feature `vitals`

*Code : `lib/features/vitals/` · Index : [README.md](README.md) · Règles de code : [AGENTS.md](../../AGENTS.md)*

**Rôle** : enregistrer les signes vitaux et la glycémie, et les montrer en **courbes**.

**Ce qu'elle fait**
- **Saisir un relevé** pour un patient : date et heure, tension (systolique / diastolique), pouls, fréquence respiratoire, température, saturation, **glycémie (mg/dL), poids (kg) et diurèse (mL/h)**. On ne remplit que les valeurs mesurées.
  La tension se saisit dans deux champs numériques distincts, **TA systolique** et **TA diastolique** (mmHg). Les deux valeurs sont nécessaires pour enregistrer une tension ; elles restent associées dans le relevé, l’historique et les courbes.
- **Historique** de tous les relevés du séjour, avec leur auteur.
- **Courbes** pour chaque paramètre (température, tension, pouls, glycémie…), sur tout le séjour ou sur une période.
- **Valeurs anormales mises en évidence** (fièvre, tension basse, saturation basse…).
- Saisir un relevé veut dire que **le patient a été vu** : ça remet à zéro son alarme « non vu » (`alerts`).

**Écrans** : saisie d'un relevé, historique et courbes (onglet de la fiche patient).

**Données** : `VitalsData`, `VitalsEntry` et `VitalInputField` ; stockage dans `vital_readings` et `vital_values` avec patient, séjour, date et auteur.

**Use cases présents** : `GetVitalsData`, `RecordVitals`.

**Qui peut s'en servir** : tout le personnel soignant, infirmiers compris.

**Dépend de** : `patients`. **Utilisée par** : `handover` (dernier relevé), `alerts` (patient vu).

Les paramètres et normes sont lus dans le catalogue local. L’ordre de départ est température, pouls, tension, SpO₂, fréquence respiratoire, glycémie, douleur, poids, diurèse (`vital_parameters.sort_order`). La diurèse complète aussi les catalogues existants lorsqu’elle est absente, sans réactiver un paramètre archivé ou supprimé. Aucune norme de diurèse n’est ajoutée par défaut. Tous les paramètres numériques configurés pour les courbes, ainsi que ceux présents dans les relevés chargés, sont consultables dans les courbes et l’historique. Sur téléphone, les puces donnent accès à toutes ces courbes. Les use cases interprètent les valeurs et valident la saisie ; le datasource écrit via `LocalWriter` puis annonce `ClinicalChange.data`. Les états vides demandent d’ouvrir un dossier. Les libellés de lecture restent au féminin (« Normale », y compris pour le pouls), écart visuel recensé dans le suivi.

### Surveillance par service

Les champs du nouveau relevé suivent le **service du séjour ouvert**, indépendamment
du service affiché dans la navigation :

| Profil | Constantes proposées |
| --- | --- |
| Chirurgie | TA systolique/diastolique, pouls, fréquence respiratoire, température, SpO₂ |
| Gynéco-obstétrique | Mêmes constantes que Chirurgie |
| Médecine interne | Chirurgie + glycémie, poids, diurèse |
| Pédiatrie | Médecine interne + taille, périmètre brachial, périmètre crânien |

La tension reste un paramètre à deux valeurs. Taille et périmètres sont en cm et
acceptent les décimales ; aucune nouvelle norme clinique n’est inventée.
Les anciens catalogues sont complétés sans réactiver les paramètres archivés ou
supprimés. Les mesures antérieures restent consultables après changement de profil,
même si leur paramètre n’est plus proposé à la saisie.

La configuration synchronisable est dans `establishment_settings`, clé
`clinical.surveillance.<unitId>`, valeur JSON : `vital_codes` (liste ordonnée ou
`null` pour le catalogue global) et `pediatric_admission` (booléen). Cette
configuration est modifiable dans les données de paramétrage ; aucun nouvel écran
de réglage n’est ajouté. Le modèle HGR initialise les profils des services ci-dessus ;
les installations existantes reçoivent la même association à la première lecture.
Les noms ne servent qu’à cet amorçage. Ensuite le profil dépend de l’identifiant du
service et survit à son renommage. Une autre unité conserve le catalogue global ou
peut recevoir sa propre liste de paramètres.
