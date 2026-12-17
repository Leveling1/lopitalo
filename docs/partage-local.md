# Partage local entre téléphones

Le moteur vit dans `features/sync/data/local_engine/`. Il utilise uniquement la
base locale, sans appel au serveur et sans modification de Supabase. Les actions
de l’interface passent par `RunLocalSync`, son repository et le bloc de synchronisation.

## Enrôler un téléphone

Les deux téléphones rejoignent le même Wi-Fi ou le point d’accès d’un téléphone,
même sans internet. Une personne ayant `devices.manage` (ou le propriétaire)
ouvre le partage QR, choisit « Enrôler un téléphone », puis le compte destinataire.
Le nouveau téléphone ouvre « Rejoindre mon établissement » et scanne le QR.

Décision validée : **un téléphone est lié à un seul compte** (`devices.account_id`).
La connexion à un autre compte est refusée, même avec un mot de passe correct.
À réception, le compte déclaré par une opération doit être celui du téléphone
signataire. Les noms de rôles ne sont jamais utilisés pour autoriser l’enrôlement.
« MD » signifie Médecin Directeur ; c’est la permission qui compte dans le code.

Le QR contient l’établissement, l’adresse IPv4 locale du serveur, la clé publique
Ed25519 du téléphone administrateur et un jeton aléatoire de 256 bits, valable
3 minutes. **La clé de l’établissement n’est pas dans le QR.** Le jeton donne une
clé AES-GCM pour la demande et la réponse initiales, avec des contextes distincts.
Le nouveau téléphone signe sa demande avec sa propre clé. Il vérifie la réponse
avec la clé publique scannée. L’administrateur consomme le jeton une seule fois,
enregistre la clé publique et le compte choisi dans `devices`, et transmet la clé
partagée ainsi qu’une copie transactionnelle des données, du journal et des versions.

Les jetons en cours restent en mémoire : un redémarrage les invalide. Un échec
après consommation exige un nouveau QR ; le téléphone enregistré peut alors
rester sans usage et être révoqué. Le transfert initial est limité à 8 Mio avant
chiffrement. Une copie plus grande échoue explicitement, sans installation partielle.
Le QR d’enrôlement est un secret temporaire : le scanner autorise l’enrôlement
au compte choisi par l’administrateur.

## Échange Wi-Fi

`PeerTransport` abstrait le transport. L’implémentation native annonce
`_lopitalo._tcp` via Bonsoir et sert trois routes POST via Shelf : `enroll`, `key` et
`exchange`. Les métadonnées mDNS servent uniquement à découvrir une adresse.
Le client accepte uniquement les adresses IPv4 privées/locales explicites, sans
redirection HTTP. La première interface locale est proposée pour l’enrôlement.

Les paquets d’échange sont signés en Ed25519 puis chiffrés en AES-256-GCM avec
la clé partagée de l’établissement ; chaque chiffrement tire un nonce neuf.
L’établissement, le type de message, le nonce et le lien à la requête sont
vérifiés. Les messages réseau expirent après 5 minutes ; les nonces reçus sont
mémorisés pendant 10 minutes pour refuser le rejeu, avec une limite de mémoire.
Les téléphones doivent avoir des heures à moins de 5 minutes pour le protocole.
Le HLC vérifie séparément la limite d’avance d’un jour prévue par le projet.

### Accord sur la clé de partage

Un téléphone activé par internet n’a jamais reçu la clé de partage. Avant le
premier échange, `KeyAgreement` met les deux téléphones d’accord sans QR ni
internet : chacun signe avec la clé de son appareil, déjà présente dans `devices`
chez l’autre ; la clé passe dans un secret éphémère X25519 (HKDF, AES-GCM). Si
les clés diffèrent, la plus petite est gardée, donc tous les téléphones finissent
avec la même. Un appareil inconnu, révoqué ou d’un compte suspendu est refusé :
deux téléphones qui ne se connaissent pas encore doivent d’abord passer chacun
une fois par internet, ou utiliser l’enrôlement.

### Journal

L’initiateur envoie son vecteur et un résumé par origine ; le pair renvoie son vecteur et les opérations
manquantes ; l’initiateur fusionne et renvoie les opérations manquant au pair,
qui accuse réception. Aucun verrou de base ne reste détenu pendant l’attente
réseau : des échanges simultanés ne se bloquent pas mutuellement.

Les signatures d’origine restent inchangées lors du relais. Une nouvelle
opération doit avoir le bon établissement, le bon schéma, une signature valide,
un appareil non révoqué lié à l’auteur, et un auteur autorisé dans son périmètre.
Les droits sont vérifiés avec l’état **actuellement connu** du récepteur ; un
historique ancien devenu interdit est refusé plutôt qu’accepté sans preuve.
Un compte en attente peut activer son propre mot de passe depuis son appareil
lié, sans modifier ses rôles ou les autres comptes.

La fusion compare numériquement les HLC, champ par champ, et conserve toute
opération acceptée dans `ops`, même perdante. Les opérations identiques déjà
présentes sont dédupliquées. Les identifiants et horodatages réutilisés avec un
autre contenu sont refusés. Les tables en ajout seul et les traces d’accès ne
se modifient pas. Une création absente ou un périmètre non vérifiable fait
refuser l’opération, **sans bloquer les autres**. Les refus d’un lot sont réessayés
tant que le lot avance : le dossier d’un patient arrive avant l’admission qui
prouve le service de son auteur. Une origine qui garde un refus ne fait pas
avancer son vecteur ; la suite sera redemandée. Les lots du serveur restent atomiques.
Un long journal part en plusieurs lots de 2 Mio. Une ligne déjà reçue dans la copie
d’activation accepte l’opération qui l’a créée.

Le moteur reçoit les HLC pour faire avancer l’horloge des écritures suivantes et
annonce les changements aux blocs cliniques. Une révocation de l’appareil local
ou la désactivation de son compte détruit sa base et ses clés. Un téléphone déjà
révoqué peut seulement recevoir l’opération de révocation signée, sans accéder
au journal clinique : il la vérifie avant d’effacer ses secrets. L’effacement de
sécurité de l’authentification efface également la clé de partage persistante.

## Secours QR

Tout membre du personnel peut afficher, scanner et relayer les QR de données,
sans permission de gestion des appareils. L’enrôlement d’un nouveau téléphone
reste réservé à `devices.manage` (ou au propriétaire). Le premier appareil actif
peut initialiser la clé de partage quel que soit le compte lié. Si d’autres
appareils sont déjà enregistrés et que la clé manque, l’écran demande un premier
échange par Wi-Fi ou point d’accès avec un collègue, qui donne la clé.

Le journal est enveloppé, signé et chiffré avec le même protocole, puis découpé
en fragments de 900 caractères, au plus 1 024 fragments. Chaque QR porte
l’empreinte SHA-256 du paquet, son index et le nombre total de fragments.
L’affichage avance toutes les 2 secondes et boucle automatiquement. Le lecteur
accepte un ordre quelconque et les doublons identiques, refuse les mélanges et
les doublons contradictoires, puis vérifie l’empreinte, le chiffrement et les signatures.
Les paquets QR expirent après 24 heures pour permettre une lecture manuelle longue.

Un transfert QR ne certifie pas un préfixe complet par origine et **n’avance pas
`sync_state`**. Les opérations reçues sont conservées et dédupliquées pendant le
prochain échange Wi-Fi. Cela évite de masquer des trous dans le journal.
Le QR est un secours pour de petits journaux ; au-delà de la limite de fragments,
il faut utiliser le Wi-Fi. Aucun paquet n’est tronqué silencieusement.

## Plateformes et validation

Sur le web, un import conditionnel remplace le transport natif par une
implémentation sans effet et les actions de partage affichent leur indisponibilité.
La caméra de partage n’y est pas créée. Aucun `dart:io`, Bonsoir ou Shelf natif
n’est chargé dans la branche Web.

Android : permissions caméra et réseau, lecteur ML Kit embarqué par défaut
(pas de téléchargement préalable), HTTP autorisé pour les enveloppes chiffrées.
iOS : description caméra/réseau local, service Bonjour et accès réseau local ATS.
Le moteur fonctionne tant que l’application reste en cours d’exécution. Il ne
crée pas de service Android de premier plan et ne promet pas un fonctionnement
écran éteint ; iOS ne garantit pas l’exécution en arrière-plan.

Les tests couvrent signatures, altération, révocation, auteur lié, droits,
activation du compte lié, fusion et rollback, chiffrement, rejeu, copie initiale,
échanges simultanés, découpage/réassemblage et désactivation Web. Les essais
sur deux vrais téléphones Android et sur iOS restent indispensables pour valider
les permissions, la caméra, le multicast et les restrictions propres aux appareils.
La compilation Web valide la séparation des imports ; la base Web conserve ses
prérequis existants (`sqlite3mc.wasm`).
