# Paramètres — stockage local

Les écrans lisent SQLite, sans réseau ni données de démonstration. Les écritures partagées passent par `LocalWriter` : ligne, versions des champs et opération signée sont validées dans la même transaction. Une notification `ClinicalChange.data` suit la validation ; `SettingsBloc` écoute `WatchClinicalChanges` et oublie son état au changement de session.

| Réglage | Stockage | Autorisation |
|---|---|---|
| Nom des salles, préfixe et nombre de lits, suppression des salles vides | `rooms`, `beds` | `organization.manage` |
| Nom, couleur et délai « non vu » des priorités | `priority_levels` | `settings.manage` |
| Nom, description, périmètre et permissions des rôles | `roles`, `role_permissions` | `users.manage` |
| Début des gardes de jour et de nuit | `establishment_settings`, clés `care.day_shift_start_hour` et `care.night_shift_start_hour` | `settings.manage` |
| Consultation des clés de sécurité | `establishment_settings`, préfixe `security.` | `settings.manage` |
| Taille du texte | `local_session.text_size` | Compte connecté |

Les gardes commencent à 6 h et 18 h si les clés ne sont pas encore installées. Les heures doivent être distinctes, entre 0 et 23. Un délai « non vu » vide désactive ce délai ; une valeur saisie doit être un entier strictement positif. L'enregistrement des priorités est atomique.

Les rôles système sont protégés. Un changement de permissions ne peut pas retirer le dernier gestionnaire actif (`users.manage`). Recocher une permission réactive sa ligne supprimée par `LocalWriter.restore`, avec une opération signée : aucune nouvelle ligne ne viole l'unicité serveur. Les heures de garde réutilisent elles aussi leurs clés existantes après suppression logique. Les droits du compte connecté sont relus après la modification d'un rôle. Les lectures et écritures excluent les lignes supprimées et celles d'un autre établissement. La visibilité administrative repose sur les permissions, jamais sur un nom de rôle comme « MD ».

La migration SQLite v1 → v2 ajoute `local_session.text_size`, initialisé à 0. Ce champ ne passe jamais par `LocalWriter` et ne produit aucune opération synchronisée. Les choix Normale, Grande et Très grande appliquent respectivement un facteur 1, 1,15 et 1,3 au réglage système, en conservant sa mise à l'échelle non linéaire. Aucun changement du schéma serveur n'est nécessaire.

L'entrée « Verrou du téléphone » explique l'utilisation du verrou système, sans créer de PIN propre à l'application. `pin_pad.dart` est conservé sans être utilisé ; les réglages sont lus dans SQLite.

L'entrée « À propos » (`/settings/about`, ouverte à tous) explique en mots simples ce qui protège les données et ce que chacun doit faire : mot de passe, verrou, perte du téléphone, traces de consultation, travail hors ligne. Les textes sont dans `SecurityAdvice` ; trois courtes animations les illustrent et s'arrêtent si le téléphone demande de réduire les animations. Aucun détail de chiffrement n'y figure. « Code de l'établissement » est visible par tous.

Les tests de `test/features/settings/` utilisent une vraie base SQLite chiffrée et des données fictives : migration, isolation des établissements, suppression logique, opérations signées, permissions, validation, sauvegarde et rechargement du bloc.

Dans « Salles et lits », la modification conserve les identifiants et affectations des lits existants. Une réduction du nombre de lits retire les derniers lits de la série uniquement s’ils sont vides. La suppression d’une salle demande confirmation et est refusée si un lit est occupé. Les suppressions sont logiques et passent par `LocalWriter`, avec leurs opérations signées ; les anciens séjours restent conservés. Ces actions sont limitées au service affiché et aux comptes autorisés.

Le retour depuis « Synchronisation » dépile la page si un historique existe ; une ouverture directe revient aux paramètres.
