# Première activation du personnel

Un code de six caractères identifie un compte créé par l’établissement. Sur un téléphone neuf, aucune base locale ne permet de retrouver ce compte : la première activation par invitation nécessite donc Internet. Après activation, le compte, les rôles, le périmètre et l’organisation sont installés dans la base chiffrée. Les connexions suivantes utilisent le code de l’établissement, le nom complet (`NOM POSTNOM PRENOM`) et le mot de passe local, sans réseau. Ces informations sont jointes à l’invitation. La session reste ouverte sans expiration automatique, même après redémarrage ; une déconnexion volontaire exige une nouvelle connexion.

## Parcours

1. Le propriétaire crée le compte localement. L’application tente de publier son invitation avec sa session serveur confirmée. Si la publication échoue, le compte et le code restent disponibles localement ; l’écran explique le problème et propose de republier le même code sans créer un deuxième compte.

   La création et la réémission rendent le code local immédiatement. Le bloc
   lance ensuite la publication séparément : la page QR affiche son avancement
   et permet de réessayer après un échec. Une réponse réseau ne redéclenche
   pas l’ouverture de la page et ne remplace pas un code plus récent. Pendant
   la préparation locale, l’action est désactivée et indique son avancement.
   Le statut de publication vient après le QR et sa validité, puis la carte
   « Pour se connecter ensuite » (code de l’établissement, identifiant).
   La publication synchronise d’abord le compte créé. Un code inconnu sur un
   téléphone déjà rattaché déclenche une synchronisation, puis un nouvel essai.
   Le rafraîchissement des droits après synchronisation conserve la session
   ouverte et l’état des écrans : il n’annonce pas une nouvelle connexion.
   L’annonce de connexion reste réservée à l’ouverture effective d’une session.
   Si aucun code n’est disponible, la page garde une explication et un retour
   vers le personnel, y compris lors d’une ouverture sans historique.
2. Le nouveau téléphone scanne le vrai QR d’invitation ou saisit les six caractères. Le QR contient seulement le type `lopitalo.invite.v1` et le code, aucune donnée personnelle ni clé. Le code scanné est transmis à l’écran par les données de navigation, sans apparaître dans l’URL.
3. Si l’appareil n’est pas rattaché, le repository demande au datasource distant une prévisualisation : établissement, personne, rôle et services. Le bloc invalide cette prévisualisation dès que la saisie change et ignore les réponses devenues anciennes.
4. Après « C’est bien moi », la personne choisit son mot de passe. Le serveur consomme atomiquement l’invitation et renvoie l’organisation et ce seul compte. L’appareil crée sa clé de signature et son empreinte Argon2id, puis installe la copie, l’appareil et la session dans une transaction locale. Aucun rôle administrateur n’est ajouté au personnel.
5. Une coupure après la consommation du code peut être reprise pendant 24 heures avec un identifiant aléatoire enregistré dans le stockage sécurisé avant l’appel. Un autre appareil ne peut pas reprendre une invitation déjà utilisée. Le secret de reprise est lié à la clé du téléphone et supprimé après installation : un effacement de sécurité ne permet pas de réactiver le compte avec l’ancien code.

Sur un téléphone déjà rattaché, la vérification et l’activation continuent de fonctionner localement. L’enrôlement local par un administrateur, sur le même Wi-Fi, conserve son QR distinct et ne nécessite pas Internet.

## Serveur et limites du prototype

Les invitations sont conservées dans `private.staff_invitations`, sans accès direct pour `anon` ou `authenticated`, avec RLS activé. Les fonctions publiques sont des façades `SECURITY INVOKER` ; les lectures et écritures privilégiées restent dans le schéma privé. La publication exige un propriétaire actif avec e-mail confirmé, et le serveur déduit son établissement de `auth.uid()`. Il refuse les autres établissements et les tables non autorisées. Seules l’organisation et les informations du compte invité sont publiées, sans données cliniques, mot de passe, empreinte de code local ou secret d’appareil.

Le serveur conserve une empreinte SHA-256 du code. La lecture et la consommation partagent un compteur transactionnel global de 60 tentatives par minute, y compris les codes inexistants. Les refus sont retournés en JSON pour conserver le compteur ; une exception annulerait ses écritures. Ce plafond protège le prototype mais peut temporairement ralentir tous les établissements. Une limitation par origine devra compléter ce mécanisme pour un déploiement à grande échelle.

Un nouveau code publié remplace le précédent. Une suspension reste immédiate hors ligne ; la révocation de l’invitation est conservée dans une file du stockage sécurisé et retentée à l’ouverture du personnel ou avant une publication. Elle ne prend effet côté serveur qu’après transmission. La durée maximale acceptée par le serveur pour une invitation publiée est de 30 jours ; le réglage local reste de 7 jours par défaut.

La publication en ligne est actuellement réservée au propriétaire authentifié auprès du serveur. Les autres administrateurs peuvent créer les comptes localement et utiliser l’enrôlement local. Leur publication en ligne nécessitera l’authentification serveur des appareils, qui n’est pas encore implémentée.

Cette copie d’amorçage ne remplace pas la synchronisation clinique serveur. L’activation modifie d’abord le compte sur le téléphone invité. À son premier échange serveur, l’enrôlement publie une copie minimale versionnée (`status`, `activated_at`, `activation_attempts`) dans le flux de synchronisation. Le téléphone administrateur reçoit alors le statut actif, même avec un curseur déjà ouvert. Hors ligne, il conserve le dernier statut reçu. La migration `20261213223000_sync_staff_activation.sql` rattrape les comptes actifs déjà enrôlés par invitation ; elle exclut les comptes suspendus, supprimés, remis en attente et les invitations révoquées. La remise de la clé de partage local reste réservée à l’enrôlement local autorisé.

Les anciennes images de QR de maquette et les codes qui n’ont jamais été publiés ne peuvent pas être retrouvés sur Internet. Installer la nouvelle version sur les deux téléphones et générer/publier une nouvelle invitation.

## Numéro de téléphone dans l’invitation

> Depuis le 16 décembre 2026, le numéro ne sert plus d’identifiant de connexion.
> Il reste transmis avec le compte, pour envoyer l’invitation.

La migration `20261215120000_preserve_staff_invitation_phone.sql` conserve
`contact_phone` pour le seul compte invité. L’export local transmet ce champ,
la prévisualisation le propose comme identifiant et l’installation le conserve
pour les connexions hors ligne. Un téléphone absent ou vide laisse le nom
d’utilisateur comme identifiant. Les mots de passe, empreintes d’activation,
identifiants du fournisseur et e-mails restent exclus de l’export.

Le défaut précédent supprimait le téléphone à la fois dans l’application et
dans la fonction SQL de publication. Il faut donc appliquer cette migration
sur le serveur et mettre à jour l’application de l’administrateur. Pour un
compte pas encore activé, générer et publier une nouvelle invitation avec cette
version : republier le même code conserve volontairement son état existant.

Une mise à jour de l’application ne recrée pas un téléphone déjà perdu sur un
appareil activé. Pour ces comptes, le nom d’utilisateur attribué par
l’administrateur reste utilisable avec le mot de passe choisi. La copie locale
doit ensuite recevoir le téléphone enregistré par l’administrateur au moyen de
la synchronisation ; la migration ne modifie pas les bases des appareils.

## Vérification

`supabase/tests/staff_activation_sync_checks.sql` vérifie la réception après un curseur existant, les versions avec une horloge décalée, l’absence de secrets dans le flux, la reprise sans doublon et le rattrapage des activations historiques. Exécuter ce fichier avec `psql -v ON_ERROR_STOP=1 -f supabase/tests/staff_activation_sync_checks.sql` : il inclut la migration pour vérifier le rattrapage. Les données fictives et les changements du test sont annulés par `ROLLBACK`.

Les tests Flutter couvrent l’installation sur une base vierge, les droits attribués, la reprise après coupure, la connexion hors ligne, les réponses réseau tardives, la publication et les révocations en attente. Les tests d’écran vérifient le compte et l’établissement avant confirmation sur téléphone, tablette et ordinateur.

Le test de régression de connexion exporte une vraie invitation depuis la base
de l’administrateur, l’installe sur une autre base, puis vérifie le numéro et le
mot de passe hors ligne après fermeture et réouverture. Les contrôles SQL
vérifient la conservation du téléphone à la publication et à la consommation,
l’identifiant de prévisualisation et le repli sur le nom d’utilisateur.

`supabase/tests/staff_invitation_checks.sql` crée uniquement des données fictives dans une transaction annulée. Il vérifie les droits SQL, l’isolation des établissements, l’expiration, le remplacement, la révocation, la consommation unique, la reprise et le compteur d’essais.

## Réactivation et première synchronisation

La migration `20261215140000_resume_staff_invitation.sql` permet à un appareil
qui a conservé sa clé de consommer une nouvelle invitation pour le même
compte. Le serveur vérifie le reçu de moins de 24 heures, la clé de signature,
l’établissement et la version du statut en attente. Une clé révoquée ou une
ancienne invitation ne peut pas réactiver le compte. La migration ne modifie
aucun compte à elle seule. Le téléphone doit envoyer une requête signée.

Si le statut reste en attente, synchroniser d’abord la création ou la réémission
sur l’appareil administrateur. Laisser ensuite le téléphone invité effectuer
un échange connecté, puis actualiser la liste du personnel. Un reçu expiré
avant le premier enrôlement nécessite une nouvelle invitation.

Lors du premier échange, le journal peut contenir la réémission du code avant
la confirmation serveur. Une réémission déjà comprise dans la copie activée
ne doit ni fermer la session ni effacer le mot de passe choisi. Une suspension
plus récente continue de s’appliquer. Si le serveur refuse un lot, le client
redemande les pages sans écritures avec la même identité signée. Les envois
non acquittés restent dans la file locale.

La connexion exige toujours le mot de passe et le téléphone lié au compte.

Le test `supabase/tests/resume_staff_invitation_checks.sql` crée des données
fictives, vérifie la réception côté personnel et administrateur, puis annule
la transaction. Il couvre aussi la réinstallation, les reçus périmés par une
nouvelle émission et le refus d’une clé révoquée.
