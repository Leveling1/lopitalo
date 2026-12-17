# Lopitalo — Sécurité

*Mis à jour le 13 décembre 2026. Ce document rassemble **tout l'aspect sécurité** de Lopitalo : comptes, rôles, appareils, données sur le téléphone, échanges, serveur, traçabilité et règles de développement. Il complète [modele-de-donnees.md](modele-de-donnees.md) (les tables) et [analyse-technique.md](analyse-technique.md) (la synchronisation). En cas de contradiction sur la sécurité, c'est ce document qui compte.*

> **Statut** : exigences de sécurité à valider. Les fondations locales et le partage entre téléphones sont implémentés ; le protocole et ses limites sont décrits dans [partage-local.md](partage-local.md). Cela ne valide pas encore les exigences restantes ni les essais sur appareils réels.

---

## 1. Ce qu'on protège, et contre quoi

Lopitalo contient des **données de santé** : identité des patients, diagnostics, résultats d'examens, notes. Ce sont les données les plus sensibles qui soient. Elles sont copiées sur **chaque téléphone** du personnel, qui travaille souvent sans internet.

Rien n'est impossible à 100 % : un téléphone piraté (rooté ou jailbreaké) par une personne compétente reste un risque. Le but est de rendre l'attaque **inutile dans tous les cas courants**.

| Menace | Exemple | Réponse |
|---|---|---|
| Téléphone perdu ou volé | Un téléphone oublié dans un taxi | Base chiffrée, clé dans la puce de sécurité, verrou du téléphone, révocation (§7) |
| Copie de la base | Quelqu'un branche le téléphone sur un ordinateur | Base chiffrée, clé impossible à extraire (§7.1, §7.2) |
| Fuite hors de l'application | Capture d'écran envoyée sur WhatsApp, sauvegarde dans le cloud | Captures bloquées, sauvegardes désactivées, notifications sans nom (§7.4, §7.5) |
| Mélange entre établissements | Un hôpital voit les patients d'un autre | `establishment_id` partout, clés composées, RLS (§3) |
| Personnel hors de son périmètre | Un infirmier de pédiatrie lit les dossiers de chirurgie | Rôles et périmètres vérifiés à trois endroits (§5) |
| Curiosité | Quelqu'un lit le dossier d'un voisin, d'un parent ou d'une personnalité | Chaque ouverture de dossier est tracée (§11.2) |
| Ancien employé | Un compte reste actif après un départ | Désactivation du compte, révocation de ses appareils (§6) |
| Téléphone étranger sur le réseau local | Un intrus se connecte au point d'accès | Échanges authentifiés et chiffrés avec la clé de l'établissement (§9) |
| Modification frauduleuse | Un résultat d'examen saisi par quelqu'un qui n'est pas laborantin | Chaque modification est signée et ses droits sont vérifiés à la réception (§5, §9) |
| Fuite par l'équipe de développement | Une clé Supabase poussée sur Git | Règles de développement (§13) |

## 2. Principes

1. **Plusieurs couches.** Si une protection tombe, la suivante tient : chiffrement, puis clé dans la puce, puis verrou du téléphone, puis verrou de l'application.
2. **Le moins de droits possible.** Chacun ne voit et ne fait que ce que son rôle permet, dans son périmètre.
3. **Vérifier partout.** Une règle de sécurité est vérifiée dans l'application, **à la réception** de chaque modification par un autre appareil, et sur le serveur. Aucun appareil ne fait confiance aveuglément à un autre.
4. **Rien ne sort en clair.** Les données ne quittent l'application que chiffrées.
5. **Tout est tracé.** Chaque modification garde qui, quoi, quand et depuis quel appareil. Le journal ne se modifie pas.
6. **La sécurité ne casse pas le hors ligne.** Chaque protection doit marcher sans internet.

## 3. Séparation des établissements

Un même serveur héberge plusieurs établissements. Leurs données ne doivent **jamais** se mélanger.

- **`establishment_id` sur chaque ligne** de chaque table, en local comme sur le serveur.
- **Serveur : clés étrangères composées** `(establishment_id, xxx_id)`. SQLite ne les impose pas à l’ouverture : une ligne fille peut arriver avant son parent. L’isolation locale est contrôlée par les écritures et imports ; elle n’est pas assurée par des clés étrangères SQLite actives.
- **Contraintes d'unicité avec `establishment_id`** (n° de dossier, etc.).
- **Serveur** : règles RLS par établissement sur toutes les tables. L'établissement vient du **jeton de l'appareil**, jamais d'un paramètre de la requête.
- **Un appareil, un établissement** : un téléphone ou un navigateur enrôlé n'a que les données de son établissement.
- **Entre téléphones** : un téléphone d'un autre établissement ne peut ni lire ni envoyer de données (clé propre à l'établissement, §9).
- **Comptes** : un compte appartient à un seul établissement. Une personne qui travaille dans deux établissements a deux comptes séparés.

## 4. Comptes et connexion

### 4.1 Le propriétaire
- C'est la personne qui **enregistre l'établissement**. C'est le seul compte avec une **adresse e-mail et un mot de passe** classiques, gérés par le fournisseur d'authentification (Supabase Auth aujourd’hui, isolé dans les datasources distants).
- Le service local `RegisterEstablishment` crée le propriétaire avec une empreinte Argon2id et ouvre la session sans vérifier l'e-mail : la vérification est différée pour cette création hors ligne. Toutefois, l'assistant actuellement injecté appelle d'abord `SubmitRegistration` / `RegistrationStoreImpl`, donc le serveur ; il ne contourne pas une confirmation d'e-mail exigée par celui-ci. La récupération initiale d'un propriétaire sur un appareil vierge exige aussi un e-mail confirmé. Voir [inscription-etablissement.md](inscription-etablissement.md).
- La récupération du mot de passe par e-mail relève de l'authentification distante.
- Son rôle est protégé : il ne peut pas être supprimé ni perdre la gestion des comptes.

### 4.2 Le personnel
- Les comptes sont **créés par l'établissement** : le propriétaire, ou un rôle qui a la permission `users.manage` (MD, MCS). Personne ne crée lui-même son compte dans un établissement.
- **Connexion** : **code de l’établissement**, puis **`NOM POSTNOM PRENOM`** et mot de passe. Le code de l’établissement n’est pas un secret ; seul le mot de passe protège l’accès. Le numéro de téléphone ne sert plus à se connecter.
- **Nom d’utilisateur** interne, unique sur toute la plateforme, conservé pour la base mais jamais demandé à la personne. Les homonymes sont départagés par le compte lié au téléphone.
- **Activation** : à la création, l'application donne un **code d'activation** (valable 7 jours, à usage unique). L'écran retrouve le compte avec **le code seul**, sans identifiant à cette étape, puis la personne **choisit son propre mot de passe**. `ActivationCodes` génère six caractères, normalise en majuscules sans espaces et conserve une empreinte **SHA-256 salée** : sel aléatoire de 12 octets, format `sha256$sel$empreinte`, calcul sur `sel:code`, comparaison en temps constant. Après activation, l'empreinte et l'expiration sont effacées ; un nouveau code remplace le précédent. Après cinq codes incorrects, l'attente locale commence à 30 secondes puis double (compteurs en mémoire). Sur un appareil vierge, l'invitation distante nécessite Internet ; sur un appareil déjà rattaché, la vérification reste locale. Voir [activation-personnel.md](activation-personnel.md) pour le protocole distant, distinct du hachage local salé.
- **Mot de passe oublié** : pas d'e-mail. Le MD ou le MCS génère un **nouveau code d'activation**.
- **Règles du mot de passe** : au moins 8 caractères, au moins un chiffre, différent de l'identifiant.
- **Départ d'un employé** : le compte est **désactivé**, jamais supprimé (l'historique doit rester lisible). Ses appareils détruisent leur clé (§7.3).

### 4.3 Stockage des mots de passe
- Jamais en clair, nulle part : ni dans la base, ni dans le journal, ni dans les journaux techniques.
- Empreinte **Argon2id** avec un sel propre à chaque compte. Les réglages d'Argon2id doivent rester supportables sur un téléphone d'entrée de gamme : **à mesurer**.
- L'empreinte est synchronisée dans l'établissement : c'est ce qui permet la première connexion **hors ligne** sur un nouvel appareil. Elle n'est lisible que dans une base chiffrée (§7.1).

### 4.4 Déverrouillage : le verrou du téléphone
- **Première connexion sur un appareil** : identifiant et mot de passe.
- **Après un verrouillage manuel** : l'application se déverrouille avec le **verrou du téléphone** (code, schéma, empreinte ou visage), avec `local_auth`. L'application **n'a pas de PIN à elle** : rien à retenir de plus, rien à stocker.
- **Téléphone sans verrou d'écran** : l'application refuse d'ouvrir les données et demande d'en régler un.
- Les erreurs de code du téléphone sont gérées par le téléphone. L'application compte les **erreurs de mot de passe** : au-delà de la limite, la clé de la base est détruite (§7.2).

### 4.5 Session
- **Session persistante** (décision du 14 décembre 2026) : aucune expiration automatique après inactivité, passage en arrière-plan, redémarrage ou absence prolongée de synchronisation. Le verrouillage manuel reste disponible avec le verrou du téléphone.
- Une erreur temporaire de lecture ou de réseau au rafraîchissement ne déconnecte pas l’utilisateur, et une lecture ratée du stockage sécurisé n’efface pas les clés. Un nouveau code d’activation ne ferme pas une session ouverte. Un compte désactivé, un appareil révoqué ou un effacement de sécurité ferme toujours l’accès.
- **Déconnexion** : la session locale est fermée. Les données restent chiffrées sur l'appareil pour la prochaine connexion.

## 5. Rôles et permissions

- Les rôles et leurs permissions sont des **données**, propres à chaque établissement (`roles`, `role_permissions`). Le **catalogue des permissions** est fixé par le code (`permissions`).
- Chaque rôle a un **périmètre** : ses unités, certaines unités, ou tout l'établissement.
- **Qui voit un patient** : le personnel des unités où le patient a eu une visite ou un séjour, plus les rôles dont le périmètre est tout l'établissement. Le laboratoire ne voit que les examens.
- Une permission est vérifiée à **trois endroits** :
  1. dans l'application, par le use case, avant d'écrire ;
  2. **à la réception** d'une modification venue d'un autre appareil : si l'auteur n'avait pas le droit (par exemple un résultat d'examen saisi par quelqu'un qui n'est pas laborantin), la modification est **refusée** ;
  3. sur le serveur, avec la même règle.
- **Garde-fou** : un établissement garde toujours au moins un compte actif avec `users.manage`. Le rôle du propriétaire ne peut pas être retiré.
- Un changement de rôle est une modification comme une autre : il est tracé dans le journal.
- **Interface selon les droits** : les règles sont rassemblées dans `lib/core/access/app_access.dart`. `AppAction` relie chaque action de l'interface aux permissions qui l'autorisent (une seule suffit, comme dans les use cases) ; `AccessRules.routes` donne l'action nécessaire pour ouvrir chaque écran ; `AccessRules.workspaceFor` choisit l'accueil (soins, laboratoire, direction) d'après les permissions, jamais d'après le nom du rôle. La session porte ces droits (`Session.access`). Le menu n'affiche que les écrans permis, le routeur renvoie vers l'accueil un écran interdit, et les écrans masquent leurs boutons avec `AccessGate`, `context.allows(...)` ou `context.canOpen(...)` (`lib/core/widgets/access/`). Ces filtres évitent les impasses ; le contrôle reste celui des use cases.

## 6. Appareils

- **Enrôlement** : un administrateur ayant `devices.manage` choisit le compte et affiche un **QR code**. Il contient l’établissement, l’adresse locale, la clé publique de l’appareil administrateur et un jeton à usage unique valable 3 minutes. La clé de synchronisation est remise dans la réponse chiffrée, jamais directement dans le QR. Voir [partage-local.md](partage-local.md).
- **Un téléphone, un compte** (décision validée le 13 décembre 2026) : `devices.account_id` est fixé à l’enrôlement. Un autre compte ne peut pas se connecter dessus ; chaque opération doit être signée par un appareil lié à son auteur.
- À l'enrôlement, l'appareil **génère sa propre paire de clés**. Sa clé publique est enregistrée dans `devices`. Il reçoit un **jeton d'appareil** pour parler au serveur.
- Le MD voit la **liste des appareils** de l'établissement : à qui, quel type (Android, iOS, web), dernière synchronisation.
- **Révocation** (`devices.revoked_at`) : un appareil révoqué ne peut plus échanger avec personne. Ses modifications signées après la révocation sont refusées partout. Il détruit sa clé dès qu'il apprend sa révocation (§7.3).

## 7. Données sur l'appareil (au repos)

**But** : un téléphone volé ou une base copiée ne donne **aucune donnée lisible**, et l'application elle-même ne laisse rien fuir.

### 7.1 Toute la base est chiffrée
- La base locale est chiffrée en entier avec **chacha20** (chiffrement par défaut de SQLite3MultipleCiphers) avec **SQLite3MultipleCiphers**, fourni par `sqlite3` (version 3) et utilisé par `drift`. Copier le fichier ne donne que du bruit.
- `sqlite3` v3 est configuré avec `source: sqlite3mc` dans `pubspec.yaml`. L'ouverture applique `PRAGMA key` avant toute lecture et refuse SQLite sans chiffrement. `sqlcipher_flutter_libs` n'est pas une dépendance du projet.
- La clé est **tirée au hasard (256 bits) à l'enrôlement**. Elle n'est jamais calculée à partir d'un mot de passe ou d'un identifiant.

### 7.2 La clé reste dans la puce de sécurité
- Rangée dans le **Keystore d'Android** (puce StrongBox quand elle existe) ou le **Keychain d'iOS**, avec `flutter_secure_storage`. Elle ne peut pas être extraite du téléphone.
- Réglage « **cet appareil seulement** » : la clé ne part dans aucune sauvegarde et ne passe pas sur un autre téléphone.
- Elle est utilisable **dès que le téléphone a été déverrouillé une fois** après son démarrage. Sans ça, la synchronisation en arrière-plan et les rappels du labo toutes les 10 min ne pourraient pas lire la base.
- **Effacement immédiat** : détruire la clé rend la base illisible sur-le-champ, sans avoir à effacer les fichiers.

### 7.3 Perte, vol, départ
| Situation | Ce qui se passe |
|---|---|
| Appareil révoqué par le MD | Le téléphone détruit sa clé dès qu'il croise un autre appareil ou le serveur |
| Compte désactivé | Même chose sur tous les appareils de ce compte |
| Trop d'erreurs de mot de passe | La clé est détruite. Il faut se reconnecter et resynchroniser |
| Trop longtemps sans synchronisation | Le mot de passe complet est redemandé. Ça limite le temps pendant lequel un téléphone révoqué mais isolé reste utilisable |

### 7.4 Rien ne sort de l'application
| Fuite possible | Parade |
|---|---|
| Sauvegarde Android ou iCloud | Sauvegardes **désactivées** pour l'application |
| Captures d'écran, enregistrement de l'écran, aperçu dans les applis récentes | **Empêchés dans toute l'application** (§7.5) |
| Notifications sur l'écran verrouillé | **Aucun nom ni diagnostic** : « Un patient prioritaire n'a pas été vu ». Le détail s'affiche dans l'application, après déverrouillage |
| Exports et PDF | Dans le dossier privé de l'application, partagés par le menu de partage, puis effacés. Jamais dans « Téléchargements » |
| Presse-papiers | Pas de copie des données de santé |
| Clavier qui apprend les mots | Apprentissage désactivé sur les champs médicaux |
| Journaux techniques et rapports de plantage | Aucune donnée de patient dedans |

### 7.5 Pas de capture d'écran
Les captures et les enregistrements de l'écran sont empêchés **sur tous les écrans de l'application**. Le réglage se fait une seule fois, dans le code natif : aucun écran n'a à s'en occuper.

| Plateforme | Ce qui est fait | Résultat |
|---|---|---|
| **Android** | `FLAG_SECURE` sur la fenêtre de l'application | Capture refusée par le système, enregistrement et partage d'écran en noir, aperçu noir dans les applis récentes. Fiable sur tous les téléphones. |
| **iOS** | iOS ne permet pas d'interdire une capture. On affiche l'application dans une **couche protégée** du système (celle des champs de mot de passe) : la capture et l'enregistrement montrent un écran vide. En plus : contenu masqué dès qu'un enregistrement ou une recopie de l'écran démarre, et écran masqué dans le sélecteur d'applis. | Capture vide dans les cas courants. La couche protégée est une astuce connue mais non officielle : **à vérifier à chaque nouvelle version d'iOS**. |
| **Web** | Aucun navigateur ne permet de bloquer une capture | **Impossible à empêcher** (§8) |

Limite : personne ne peut empêcher de **photographier l'écran avec un autre téléphone**.

Ce blocage se code dans `android/` (`MainActivity`) et `ios/` (`AppDelegate`), **sans package**.

### 7.6 Le téléphone ne garde que le nécessaire
- Uniquement les données de **son établissement**.
- **Durée de conservation locale prévue** : `security.local_retention_days` vaut 180 jours au départ. La purge automatique et le rechargement de dossiers depuis le serveur ne sont pas implémentés.

## 8. Le web, point faible

Un navigateur n'a ni puce de sécurité, ni verrou de téléphone, ni blocage des captures. Sa base locale est moins bien protégée.
- Le web sert d'abord à la **direction, sur des ordinateurs de confiance**.
- **Mot de passe à chaque ouverture**, et déconnexion automatique.
- **Mode « poste partagé »** : rien n'est gardé dans le navigateur après la déconnexion.
- Chiffrement de la base dans le navigateur : `sqlite3` propose une version web chiffrée (`sqlite3mc.wasm`), mais sa documentation ne la montre qu'avec une base **en mémoire**. **À vérifier par un essai** avant de garder des données dans le navigateur.
- Un navigateur ne peut pas échanger avec les téléphones du réseau local : il ne se synchronise qu'avec le serveur.

## 9. Données en transit

### 9.1 Entre téléphones
- Implémentation locale : enveloppes signées Ed25519 et chiffrées AES-256-GCM, avec contextes, nonces et contrôle de rejeu. Protocole et limites : [partage-local.md](partage-local.md).
- Deux appareils qui se rencontrent **prouvent chacun** qu'ils appartiennent au même établissement (clé de l'établissement) et qui ils sont (clé de l'appareil). Ensuite seulement, ils échangent, sur un canal **chiffré**. Deux téléphones déjà connus de l’établissement, mais sans clé commune (activés par internet), s’accordent d’abord sur cette clé en prouvant leur identité ; un appareil inconnu, révoqué ou d’un compte suspendu est refusé.
- Chaque modification du journal est **signée par l'appareil** qui l'a faite. Un téléphone qui ne fait que **relayer** des modifications ne peut pas les falsifier.
- À la réception, chaque appareil vérifie la signature, que l'appareil n'est pas révoqué, et que l'auteur avait le droit (§5).

### 9.2 Par QR code (secours)
- Le contenu est **chiffré et signé** de la même façon. Une photo du QR code ne donne rien de lisible.

### 9.3 Avec le serveur
- **HTTPS** uniquement.
- L'appareil s'identifie avec son **jeton d'appareil**. Le serveur en déduit l'établissement.

## 10. Serveur

Supabase aujourd'hui, notre backend demain : les mêmes règles.
- **RLS par établissement** sur toutes les tables. Les règles servent de filet de sécurité, pas à porter la logique métier.
- L'application n'utilise que la **clé publique** de Supabase et le jeton de l'appareil. La clé `service_role` n'est **jamais** dans l'application ni dans le dépôt.
- Le journal `ops` est en **ajout seul** : aucune règle ne permet de le modifier ou de l'effacer.
- Seule règle appliquée par le serveur lui-même : l'attribution du **n° de dossier définitif** (voir [modele-de-donnees.md](modele-de-donnees.md)).
- **Sauvegardes** régulières du serveur, chiffrées.
- **Accès de Young Solver** (assistance, plateforme) : séparé des comptes des établissements, tracé, et sans accès aux données de patients sans l'accord de l'établissement.

## 11. Traçabilité

### 11.1 Qui a modifié quoi
- Le journal `ops` garde **chaque modification** : qui, quoi, quand, depuis quel appareil et les nouvelles valeurs dans `changes_json`. L’audit reconstruit une ancienne valeur depuis les opérations antérieures disponibles ; elle n’est pas stockée systématiquement dans chaque opération.
- Il est en **ajout seul** et signé (§9.1) : personne, même le MD, ne peut le modifier.
- Il sert d'**historique** dans l'application, visible selon les permissions.
- Les événements de sécurité y sont aussi : création et désactivation de comptes, changement de rôle, enrôlement et révocation d'appareils.

### 11.2 Qui a ouvert quel dossier
Lire un dossier sans rien modifier laisse aussi une trace. C'est ce qui décourage la curiosité : chacun sait que ses ouvertures sont enregistrées.

- **Table `record_access_logs`**, en ajout seul. `LocalWriter.logAccess` signe la ligne avec la clé Ed25519 de l'appareil, puis écrit cette ligne et une opération `insert` signée dans `ops`, dans la même transaction. La trace circule donc avec le journal ; l'écran d'audit exclut ces opérations de sa liste des modifications pour les afficher dans les consultations.
- **Ce qui compte comme une ouverture** :

| Action | Tracée ? |
|---|---|
| Ouvrir le dossier d'un patient | Oui |
| Ouvrir un onglet : constantes, résultats, transmissions, historique | Les contextes sont prévus dans la table ; les changements d’onglet ne sont pas actuellement reliés à `logAccess` |
| Exporter ou imprimer un dossier | Exigence à raccorder quand ces fonctions seront implémentées |
| Voir le nom d'un patient dans une liste, le plan des lits ou un résultat de recherche | Non |

- **Pas de doublons inutiles** : `PatientsLocalDataSource.openFile` cherche une ouverture `file` du même patient et du même compte dans les 30 dernières minutes (`security.access_log_merge_min`) avant d'appeler `logAccess`. Cette fusion est faite par l'appelant ; `logAccess` lui-même ajoute toujours une trace.
- **Hors ligne** : l'ouverture est enregistrée en local, puis synchronisée comme les autres données.
- **Qui peut lire ces traces** : les rôles qui ont la permission `audit.access.read`. Par défaut : **MD et MCS**.
- **Personne ne peut les effacer**, même le MD. Elles sont gardées aussi longtemps que le dossier.
- Dans l'application : un onglet « **Consultations du dossier** » dans l'historique de la fiche, et une recherche par personne (« quels dossiers a ouverts tel compte ? »).

## 12. Réglages de sécurité

Dans `establishment_settings`, avec une valeur de départ :

| Clé | Rôle | Valeur de départ |
|---|---|---|
| `security.lock_after_min` | Ancien délai de verrouillage, ignoré par la session persistante | 5 min (historique) |
| `security.max_password_errors` | Erreurs de mot de passe avant destruction de la clé | 5 |
| `security.max_days_without_sync` | Ancien délai sans synchronisation, ignoré par la session persistante | 30 (historique) |
| `security.local_retention_days` | Jours sans activité avant de retirer un dossier du téléphone | 180 |
| `security.activation_code_days` | Durée de validité d'un code d'activation | 7 |
| `security.access_log_merge_min` | Délai pendant lequel une même personne qui rouvre le même dossier ne crée pas de nouvelle trace | 30 min |

## 13. Règles pour le développement

- **Jamais de données de patients réelles** : ni dans le code, ni dans les tests, ni dans les exemples, ni dans les captures.
- **Jamais de secret dans le dépôt** : clés Supabase, mots de passe, fichiers `.env`. Ils vivent dans un gestionnaire de secrets ou dans les secrets de l'intégration continue.
- Le `.gitignore` exclut `.env`, `.env.*`, les fichiers de clés et `config/local*.json`. Aucune valeur secrète ne doit apparaître dans les fichiers versionnés.
- **Supabase n'est importé que** dans `data/data_sources/remote_datasource/` (règle d'AGENTS.md).
- **Aucune donnée de patient dans les journaux techniques** (`print`, `debugPrint`, rapports de plantage).
- **Nouveau package** : seulement avec accord, et en regardant s'il est maintenu.
- Avant de fusionner un changement qui touche à la sécurité (comptes, synchronisation, chiffrement, permissions) : **revue de sécurité**.

## 14. Packages et accords

Accord donné le 13 décembre 2026 pour `bonsoir`, `shelf`, `mobile_scanner`,
`qr_flutter`, les réglages natifs nécessaires et les adaptations du cœur liées
au partage local. L’enrôlement lie le téléphone au compte choisi par l’administrateur.

Accord donné le 12 décembre 2026 pour les ajouter au moment de coder la base locale :

| Package | Rôle |
|---|---|
| `drift` + `sqlite3` (version 3, avec SQLite3MultipleCiphers) | Base locale chiffrée |
| `flutter_secure_storage` | Clé de la base dans le Keystore ou le Keychain |
| `local_auth` | Déverrouillage par le verrou du téléphone |

Les réglages natifs de sauvegarde, de capture et de déverrouillage sont présents dans le code. Les essais sur appareils réels, notamment iOS, restent à effectuer. Toute nouvelle modification native suit la règle d’accord préalable d’AGENTS.md.

## 15. À vérifier ou à décider

| Sujet | Question |
|---|---|
| Web | Le chiffrement de la base dans le navigateur marche-t-il avec un stockage durable ? Essai à faire. |
| iOS | La couche protégée contre les captures marche-t-elle sur la version d'iOS du moment ? |
| Argon2id | Quels réglages restent rapides sur les téléphones de l'hôpital ? À mesurer. |
| Propriétaire | Faut-il une double authentification (code par e-mail ou application) pour le compte du propriétaire ? |
| Téléphones rootés | Refuser l'application, ou seulement avertir ? Il faudrait un package. |
| Légal et hébergement | Loi congolaise sur les données de santé, pays d'hébergement, durée de conservation. Hors V1, mais à prévoir. |

## 16. Limites de l'implémentation actuelle

Les paragraphes de politique ci-dessus fixent aussi des exigences restant à réaliser : purge automatique des anciens dossiers, exports et impressions tracés, mode web partagé et notifications système sans données sensibles. La table `scheduled_notifications` existe mais aucune alarme Android/iOS n'est programmée. Le fichier `sqlite3mc.wasm` requis par la base web est absent. Les échanges serveur du journal et l'authentification serveur des appareils ne sont pas raccordés ; les fonctions distantes de compte et d'invitation ne constituent pas une synchronisation clinique. Le partage local et ses contrôles effectifs sont détaillés dans [partage-local.md](partage-local.md).
