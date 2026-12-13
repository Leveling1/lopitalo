# Feature `sync`

*Code : `lib/features/sync/` · Index : [README.md](README.md) · Règles de code : [AGENTS.md](../../AGENTS.md)*

Le moteur local, l’enrôlement, les QR réels et l’état lu dans SQLite sont
implémentés. Voir [le protocole, les limites et les essais à effectuer](../partage-local.md).
La synchronisation avec le serveur est implémentée derrière un contrat indépendant du fournisseur, avec un premier adaptateur Supabase. Voir [le protocole et la mise en service](../synchronisation-backend.md).

**Rôle** : c'est le cœur technique. Grâce à elle, toutes les autres features marchent sans internet, et les données circulent entre les téléphones et vers le serveur.

**Ce qu'elle fait**
1. **Journal des modifications.** Chaque création ou modification faite dans l'appli est enregistrée en local sous forme d'**opération** : quoi, quelle valeur, qui, quel téléphone, quand. On n'efface jamais une opération.
2. **Partage entre téléphones proches, sans internet.**
   - Les téléphones connectés au même Wi-Fi local se trouvent automatiquement. Ce Wi-Fi peut être le **point d'accès d'un des téléphones**, ou un routeur existant même sans internet.
   - Ils s'échangent ensuite les opérations qui manquent à l'autre.
   - Les données passent de proche en proche : un téléphone transmet aussi ce qu'il a reçu des autres.
3. **Secours par QR code** : un téléphone affiche un QR code, l'autre le scanne. Ça sert à activer un nouveau téléphone ou à transmettre une info urgente quand le Wi-Fi ne marche pas.
4. **Synchronisation clinique serveur automatique** : le journal est envoyé et reçu en arrière-plan, avec acquittements persistants et curseur de reprise. WorkManager / BGTaskScheduler prennent le relais quand le système le permet.
5. **Pas de conflit entre deux modifications faites hors ligne** :
   - les relevés, résultats et notes sont des **ajouts**, donc ils ne se gênent jamais ;
   - pour un champ modifiable, c'est **la modification la plus récente qui gagne**, et l'ancienne valeur reste dans le journal.
6. **Contrôle à la réception** : un téléphone refuse une opération que son auteur n'avait pas le droit de faire.

**Écrans**
- **État de la synchro** : dernière synchro avec le serveur, nombre de modifications pas encore partagées, téléphones vus récemment.
- **Partage par QR** : afficher un QR code, en scanner un.

**Données** : `SyncData` pour les écrans, `SyncOperation` pour les opérations signées, appareils, pairs et versions locales pour les échanges et leur revue.

**Use cases présents** : `GetSyncData`, `RunLocalSync`, `RunBackendSync`, `WatchSyncActivity`, `ResolveSyncConflict`.

**Règles importantes**
- Le moteur local ne dépend pas de Supabase. Le transport distant implémente `SyncBackend`, un contrat Dart pur ; les adaptateurs Supabase de comptes sont confinés aux datasources distants d’authentification, d’établissement et de personnel.
- Le format des opérations est **le nôtre**. C'est le même entre deux téléphones et avec le serveur.
- Les échanges sont asynchrones. Les travaux natifs demandent aussi des tentatives en arrière-plan ; le système en choisit la cadence.

**Utilisée par** : toutes les features qui enregistrent des données.

**Raccordement des écrans à SQLite et au moteur local**
- `GetSyncData` lit `ops`, `devices`, `sync_peers` et `sync_state` dans une transaction locale. Le compteur correspond aux opérations sans acquittement serveur (absence de reçu pour le backend courant dans `backend_sync_receipts`), y compris celles reçues par P2P. Un échange Wi-Fi ne le remet pas à zéro. Le volume restant sur un autre téléphone est inconnu ; un appareil enrôlé n'est pas présenté comme détecté à proximité.
- `WatchSyncActivity` observe le journal, les pairs, les appareils, le vecteur et les versions ; le bloc regroupe les notifications avant de relire les données. Les dates et volumes d'échange proviennent des échanges terminés, sans progression simulée.
- Le partage propose l'enrôlement et les QR de secours. Le scan d'enrôlement ouvre l'authentification ; un import de secours terminé revient à l'écran précédent. L'écran Wi-Fi lance le moteur sur les pairs découverts, affiche les échecs et permet de réessayer ou d'arrêter.
- La revue compare les dernières mises à jour de deux origines différentes pour un champ clinique, en prenant `field_versions` comme référence gagnante. Les HLC ne prouvent pas la concurrence : l'écran présente des versions à revoir, pas une certitude de conflit causal. Les ajouts seuls, métadonnées, numéros attribués et secrets sont exclus. Les droits et le périmètre du compte courant sont vérifiés avant affichage et avant écriture.
- `ResolveSyncConflict` vérifie encore les versions dans la transaction, puis `LocalWriter` crée une nouvelle opération signée portant uniquement le champ choisi. Une référence locale de revue `__sync_review__:<champ>` dans `field_versions` acquitte les versions examinées sans supprimer le journal ni changer le schéma. Cette référence n'est pas une colonne métier et ne modifie pas le protocole d'opérations. La valeur choisie circule normalement ; les autres appareils gardent leur propre état de revue et peuvent encore proposer une vérification. Une nouvelle valeur distante postérieure peut rouvrir la revue.
- Tant que `patients.file_number` reste vide, le numéro `P-<appareil>-NNNN` porte la mention « provisoire » dans le dossier, le formulaire d'admission et la revue de versions. Seul un numéro attribué par le serveur remplace cet affichage.
- L’application lit SQLite ; les tests construisent leurs propres données fictives, sans simulation de progression dans les écrans.
