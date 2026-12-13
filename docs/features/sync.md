# Feature `sync`

*Code : `lib/features/sync/` · Index : [README.md](README.md) · Règles de code : [AGENTS.md](../../AGENTS.md)*

Le moteur local, l’enrôlement, les QR réels et l’état lu dans SQLite sont
implémentés. Voir [le protocole, les limites et les essais à effectuer](../partage-local.md).
La synchronisation avec le serveur reste à implémenter.

**Rôle** : c'est le cœur technique. Grâce à elle, toutes les autres features marchent sans internet, et les données circulent entre les téléphones et vers le serveur.

**Ce qu'elle fait**
1. **Journal des modifications.** Chaque création ou modification faite dans l'appli est enregistrée en local sous forme d'**opération** : quoi, quelle valeur, qui, quel téléphone, quand. On n'efface jamais une opération.
2. **Partage entre téléphones proches, sans internet.**
   - Les téléphones connectés au même Wi-Fi local se trouvent automatiquement. Ce Wi-Fi peut être le **point d'accès d'un des téléphones**, ou un routeur existant même sans internet.
   - Ils s'échangent ensuite les opérations qui manquent à l'autre.
   - Les données passent de proche en proche : un téléphone transmet aussi ce qu'il a reçu des autres.
3. **Secours par QR code** : un téléphone affiche un QR code, l'autre le scanne. Ça sert à activer un nouveau téléphone ou à transmettre une info urgente quand le Wi-Fi ne marche pas.
4. **Synchronisation avec le serveur** dès qu'internet est disponible : envoi et réception des opérations.
5. **Pas de conflit entre deux modifications faites hors ligne** :
   - les relevés, résultats et notes sont des **ajouts**, donc ils ne se gênent jamais ;
   - pour un champ modifiable, c'est **la modification la plus récente qui gagne**, et l'ancienne valeur reste dans le journal.
6. **Contrôle à la réception** : un téléphone refuse une opération que son auteur n'avait pas le droit de faire.

**Écrans**
- **État de la synchro** : dernière synchro avec le serveur, nombre de modifications pas encore partagées, téléphones vus récemment.
- **Partage par QR** : afficher un QR code, en scanner un.

**Données** : `Operation` (id, entité, id de l'élément, champ, valeur, auteur, téléphone, horodatage), `Peer` (téléphone connu, dernière rencontre), `SyncStatus`.

**Use cases** : `RecordOperation`, `SyncWithPeer`, `SyncWithServer`, `ExportOperationsAsQr`, `ImportOperationsFromQr`, `GetSyncStatus`.

**Règles importantes**
- **Supabase n'est utilisé que dans le datasource distant de cette feature.** Le jour où on passe à notre backend, seul ce fichier change.
- Le format des opérations est **le nôtre**. C'est le même entre deux téléphones et avec le serveur.
- La synchro tourne en arrière-plan et **ne doit jamais bloquer l'interface**.

**Utilisée par** : toutes les features qui enregistrent des données.
