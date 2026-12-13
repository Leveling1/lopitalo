# Feature `auth`

*Code : `lib/features/auth/` · Index : [README.md](README.md) · Règles de code : [AGENTS.md](../../AGENTS.md)*

**Rôle** : identifier la personne qui utilise le téléphone, même sans internet.

**Inscription du propriétaire** : la préparation du formulaire reste locale. La création du compte exige internet et passe par le serveur ; si la confirmation d’e-mail est activée, le code reçu doit être validé avant de terminer. L’établissement et la session sont ensuite installés sur le téléphone pour permettre l’utilisation hors ligne. Une erreur réseau conserve le brouillon sans annoncer une inscription réussie. Le serveur doit être configuré au lancement avec `SUPABASE_URL` et `SUPABASE_PUBLISHABLE_KEY` via les paramètres `--dart-define` (valeurs jamais committées).

**Identifiant de connexion** : l’administrateur propriétaire utilise l’adresse e-mail saisie à l’inscription, sans distinction de majuscules. Cette connexion reste disponible hors ligne, y compris pour les comptes propriétaires créés auparavant avec un identifiant généré. Les autres membres du personnel conservent leur identifiant attribué.

**Première connexion administrateur sur un appareil non rattaché** : la connexion essaie d’abord la base locale. Si l’appareil n’est pas rattaché et que l’identifiant est une adresse e-mail, le serveur authentifie le propriétaire et renvoie son organisation via `get_owner_bootstrap`. L’adresse e-mail seule n’accorde aucun droit. Un propriétaire désactivé, un établissement suspendu ou un e-mail non confirmé sont refusés. Internet est nécessaire uniquement à cette récupération initiale ; les connexions suivantes utilisent l’empreinte Argon2id locale, même sans réseau. Un mot de passe local erroné ou une révocation ne déclenche jamais de repli en ligne. Un appareil déjà rattaché ne change pas d’établissement par cette opération.

**Installation locale de la copie serveur** : les UUID de l’établissement et de son organisation sont conservés. L’import initial, transactionnel, ne crée pas d’opérations de synchronisation pour les lignes recopiées. Seules les nouvelles lignes locales passent par `LocalWriter`. Les mots de passe et codes d’activation du serveur ne sont pas téléchargés. L’ancien amorçage serveur n’associant aucun rôle au propriétaire, un rôle administrateur local est créé si ce lien manque, comme lors de l’inscription initiale. Cette récupération porte sur l’organisation et les paramètres ; la synchronisation des dossiers cliniques reste un chantier distinct.

**Ce qu'elle fait**
- **Activation d'un compte sur un téléphone.** Le compte a été créé par le MD ou le MCS (`users`). Le téléphone récupère le compte (par le Wi-Fi local, un QR code ou internet), puis la personne **choisit son propre mot de passe**.
- **Connexion hors ligne** : le mot de passe est vérifié sur le téléphone, sans serveur.
- **Déverrouillage par le verrou du téléphone** (code, schéma, empreinte ou visage) pour rouvrir l'appli. Pas de PIN propre à l'appli. Un téléphone sans verrou d'écran ne peut pas ouvrir les données. **Verrouillage automatique** après quelques minutes sans activité et dès que l'appli passe en arrière-plan. Détail : [securite.md](../securite.md) §4.4.
- **Déconnexion.**
- Fournit à toute l'appli **qui est connecté** : son rôle et son ou ses services.

**Écrans** : activation, connexion, déverrouillage (fenêtre du système du téléphone).

**Données** : `Session` (utilisateur connecté, rôle, services, téléphone), identifiants stockés en local de façon sécurisée (jamais le mot de passe en clair).

**Use cases** : `ActivateAccount`, `Login`, `UnlockWithDeviceLock`, `Logout`, `GetCurrentSession`.

**Dépend de** : `users` (les comptes), `sync` (récupérer le compte sur un nouveau téléphone).
