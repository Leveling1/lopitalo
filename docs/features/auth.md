# Feature `auth`

*Code : `lib/features/auth/` · Index : [README.md](README.md) · Règles de code : [AGENTS.md](../../AGENTS.md)*

**Rôle** : identifier la personne qui utilise le téléphone, même sans internet.

**Inscription du propriétaire** : la préparation du formulaire reste locale. La création du compte exige internet et passe par le serveur ; si la confirmation d’e-mail est activée, le code reçu doit être validé avant de terminer. L’établissement et la session sont ensuite installés sur le téléphone pour permettre l’utilisation hors ligne. Une erreur réseau conserve le brouillon sans annoncer une inscription réussie. Le serveur doit être configuré au lancement avec `SUPABASE_URL` et `SUPABASE_PUBLISHABLE_KEY` via les paramètres `--dart-define` (valeurs jamais committées).

**Identifiant de connexion** : l’administrateur propriétaire utilise l’adresse e-mail saisie à l’inscription, sans distinction de majuscules. Cette connexion reste disponible hors ligne, y compris pour les comptes propriétaires créés auparavant avec un identifiant généré. Le personnel utilise le numéro de téléphone enregistré lors de la création du compte ou son nom d’utilisateur, avec son mot de passe. Le téléphone est proposé dans les invitations, les fiches et le préremplissage ; les anciens comptes sans téléphone restent accessibles par leur nom d’utilisateur. Les espaces, parenthèses, points et tirets sont ignorés pour le téléphone ; `+` et `00` sont équivalents, sans deviner d’indicatif de pays. Si un numéro correspond à plusieurs comptes locaux, la connexion par ce numéro est refusée : utiliser le nom d’utilisateur unique. Les UUID internes restent réservés aux relations entre données.

**Première connexion administrateur sur un appareil non rattaché** : la connexion essaie d’abord la base locale. Si l’appareil n’est pas rattaché et que l’identifiant est une adresse e-mail, le serveur authentifie le propriétaire et renvoie son organisation via `get_owner_bootstrap`. L’adresse e-mail seule n’accorde aucun droit. Un propriétaire désactivé, un établissement suspendu ou un e-mail non confirmé sont refusés. Internet est nécessaire uniquement à cette récupération initiale ; les connexions suivantes utilisent l’empreinte Argon2id locale, même sans réseau. Un mot de passe local erroné ou une révocation ne déclenche jamais de repli en ligne. Un appareil déjà rattaché ne change pas d’établissement par cette opération.

**Installation locale de la copie serveur** : les UUID de l’établissement et de son organisation sont conservés. L’import initial, transactionnel, ne crée pas d’opérations de synchronisation pour les lignes recopiées. Seules les nouvelles lignes locales passent par `LocalWriter`. Les mots de passe et codes d’activation du serveur ne sont pas téléchargés. L’ancien amorçage serveur n’associant aucun rôle au propriétaire, un rôle administrateur local est créé si ce lien manque, comme lors de l’inscription initiale. Cette récupération porte sur l’organisation et les paramètres ; la synchronisation des dossiers cliniques reste un chantier distinct.

**Ce qu'elle fait**
- **Activation d'un compte sur un téléphone.** Le compte a été créé par le MD ou le MCS (`users`). Le téléphone récupère le compte (par le Wi-Fi local, un QR code ou internet), puis la personne **choisit son propre mot de passe**.
- **Connexion hors ligne** : le mot de passe est vérifié sur le téléphone, sans serveur.
- **Déverrouillage par le verrou du téléphone** (code, schéma, empreinte ou visage) pour rouvrir l'appli. Pas de PIN propre à l'appli. Un téléphone sans verrou d'écran ne peut pas ouvrir les données. Ce verrouillage est demandé manuellement. La session reste ouverte en arrière-plan et après redémarrage, sans expiration liée au temps ou à l’absence de synchronisation. Détail : [securite.md](../securite.md) §4.4–4.5.
- **Déconnexion volontaire.** Une erreur temporaire de lecture ou de connexion au rafraîchissement conserve la session et permet une nouvelle tentative. Au démarrage, une erreur de lecture propose « Réessayer » sans renvoyer vers la connexion ; le réessai restaure la session locale. Le contexte de l’appareil est restauré même si la base est déjà ouverte. Un compte désactivé, un appareil révoqué ou un effacement de sécurité ferme toujours l’accès.
- Fournit à toute l'appli **qui est connecté** : son rôle et son ou ses services.

**Un téléphone, un compte** : seul le compte lié au téléphone peut s'y connecter ou s'y activer ([securite.md](../securite.md) §6). Un autre compte reçoit un message dédié (« Ce téléphone est lié à un autre compte… »), et non « identifiant ou mot de passe incorrect », dès la connexion ou la saisie du code d'invitation. Ce refus ne compte pas comme une erreur de mot de passe.

Quand le démarrage retrouve une session ouverte, il rétablit le compte en mémoire sans réécrire l’état de connexion sur le disque. Si la session est fermée ou correspond à un compte différent de celui lié au téléphone, l’écran de connexion relit l’établissement et préremplit l’identifiant du compte lié. Il affiche l’adresse e-mail du propriétaire ou le téléphone du personnel si celui-ci identifie un seul compte. Le nom d’utilisateur sert de repli. Seul le mot de passe reste à saisir et il est vérifié hors ligne.

**Écrans** : activation, connexion, déverrouillage (fenêtre du système du téléphone).

**Données** : `Session` (utilisateur connecté, rôle, services, téléphone), identifiants stockés en local de façon sécurisée (jamais le mot de passe en clair).

**Use cases présents** : `GetAccessContext`, `GetStartPoint`, `GetCurrentSession`, `CheckInviteCode`, `ActivateAccount`, `SignIn`, `UnlockSession`.

**Dépend de** : `users` (les comptes), `sync` (récupérer le compte sur un nouveau téléphone).

## Activation et création locale

`CheckInviteCode` retrouve localement le compte avec le code seul : six caractères, empreinte SHA-256 salée dans `accounts`, expiration par défaut à sept jours, usage unique. Après `ActivateAccount`, le code est effacé et le mot de passe est stocké sous forme Argon2id. L'identifiant sert aux connexions suivantes. Sur un appareil vierge, le parcours d'invitation utilise le serveur ; après enrôlement local, il fonctionne sans réseau. Voir [activation-personnel.md](../activation-personnel.md).

Le service `RegisterEstablishment` permet aussi de créer directement un établissement et son propriétaire en local, sans vérification d'e-mail. Ce saut concerne cette primitive hors ligne : le parcours de l'assistant injecté appelle actuellement `SubmitRegistration` avant elle et ne saute pas la confirmation distante éventuelle. Le document de suivi antérieur confondait ces deux chemins.

Le pavé PIN des maquettes a été remplacé par `local_auth` ; `pin_pad.dart` est conservé sans être utilisé. La fermeture de session efface les sélections de `ClinicalContext`.
