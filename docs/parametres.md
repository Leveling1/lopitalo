# Paramètres et actualisation locale

Les réglages de l’établissement sont écrits dans SQLite par `LocalWriter`,
puis annoncés aux blocs par `ClinicalContext`. Ils sont utilisables sans réseau,
avant leur synchronisation.

- `ClinicalChange.data` recharge les données déjà affichées, y compris les
  rôles et services proposés dans Personnel et les priorités des dossiers,
  admissions, plans des lits et alertes.
- Une modification des rôles ou services annonce aussi `ClinicalChange.access`.
  `SessionCubit` relit alors la session locale : droits, nom du rôle et services
  accessibles. Le rechargement de session actualise la navigation et les blocs.
- Les objets `Equatable` doivent inclure les couleurs et détails d’alarme
  affichés. Sans ces champs, une lecture à jour peut être considérée identique
  et ne pas reconstruire l’interface.

Dans Paramètres, **Services** permet de créer un service de soins ou un plateau
technique, puis de modifier son nom et son nom court. Son identifiant reste
stable ; son type reste inchangé après création. Ces actions exigent
`organization.manage`, dans les règles d’accès de l’interface et le use case.
Les créations et modifications passent par le journal local existant.

Pour chaque service de soins, **Constantes** et **Suivis cliniques** permettent
d’ajouter, de renommer, de retirer et de réactiver des champs. Ces actions
exigent également `settings.manage`. Une nouvelle constante est numérique,
avec une unité facultative et un nombre de décimales choisi à la création.
L’administrateur peut modifier l’unité d’une constante numérique ou d’une
mesure à deux valeurs pour un service. Les nouveaux relevés utilisent la
nouvelle unité. Les anciens relevés gardent leur unité et les courbes
restent distinctes, sans conversion ni reprise automatique des normes.
Les données déjà saisies restent consultables dans l’historique après un
retrait. Le changement de statut du patient continue de passer par les
niveaux de priorité de l’établissement. Le personnel voit la configuration
de son service dans les formulaires des patients auxquels il a accès. Sur
un autre appareil, les changements s’appliquent dès leur réception par la
synchronisation. La connexion du personnel déclenche cette vérification
en arrière-plan.

Les réglages par champ utilisent une ligne synchronisée dans
`establishment_settings`, sous la clé
`clinical.fields.<service>.<vital|followup>.<code>`. Les listes existantes
servent de valeurs par défaut. Un renommage du service ou du champ préserve
les identifiants. Chaque constante ajoutée possède une entrée dans
`vital_parameters` pour que ses mesures restent interprétables. Les rubriques
cliniques ajoutées sont enregistrées comme des observations de suivi avec
le code et le libellé de la rubrique dans leur contenu structuré.

**Salles et lits** conserve son écran de gestion et propose un sélecteur du
service de soins. Les salles et lits restent attachés aux identifiants des
services. L’entrée « Réglages de sécurité » est retirée ; le verrou du téléphone
reste disponible dans « Mon compte ».
