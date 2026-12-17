# Autorisations et notifications de Lopitalo

## Pourquoi Lopitalo travaille en arrière-plan sur iPhone

Le personnel peut enregistrer une modification sans réseau, ranger le téléphone
et retrouver une connexion plus tard. Lopitalo conserve le travail sur
l’appareil. iOS décide quand l’application peut se réveiller et combien de
temps elle peut travailler. Les trois valeurs de `UIBackgroundModes` décrivent
ces usages. Elles ne déclenchent pas trois demandes de consentement.

| Mode iOS | Usage dans Lopitalo | Limite |
| --- | --- | --- |
| `fetch` | Vérifier périodiquement les nouveautés et faire un échange court avec le serveur. Workmanager utilise `BGAppRefreshTask` pour `com.lopitalo.backend-sync`. | La fréquence demandée de 15 minutes ne garantit aucun horaire. |
| `processing` | Reprendre les écritures en attente quand le réseau revient, notamment après le passage en arrière-plan. La tâche `com.lopitalo.backend-sync.pending` utilise `BGProcessingTask`. | Le système peut différer ou interrompre la tâche. Les écritures non confirmées restent dans le journal local. |
| `remote-notification` | Autoriser un réveil court à la réception d’un signal distant silencieux, par exemple pour récupérer une mise à jour. | Ce mode ne suffit pas pour envoyer ou afficher un push. iOS peut limiter ou ignorer les signaux silencieux. |

Les identifiants de `BGTaskSchedulerPermittedIdentifiers` correspondent aux
deux tâches enregistrées dans `ios/Runner/AppDelegate.swift`. Le traitement
Flutter se trouve dans `lib/features/sync/data/background/`. Une reprise de
synchronisation ne doit pas dépendre de la livraison d’une notification.

## Ce que le téléphone demande au personnel

| Accès | Pourquoi l’application le demande | Si la personne refuse |
| --- | --- | --- |
| Caméra | Lire un QR d’enrôlement ou de partage chiffré. | La lecture par caméra est indisponible. Un code d’invitation publié peut être saisi à la main. |
| Face ID | Déverrouiller une session à l’aide du mécanisme du téléphone. Lopitalo ne reçoit pas les données biométriques. | Utiliser les autres moyens de déverrouillage proposés ou se reconnecter par mot de passe. |
| Réseau local | Découvrir les appareils de l’établissement sur le même réseau et échanger des modifications chiffrées sans Internet. | La découverte et le partage local sont limités. La consultation locale reste disponible. |
| Notifications | Afficher un rappel ou signaler une mise à jour sans afficher de nom, de diagnostic ni de résultat sur l’écran verrouillé. | Les alertes restent consultables dans Lopitalo. Les bannières et les sons dépendent des réglages système. |

## Rappels de visite sur iPhone

Dans Réglages → Notifications → Lopitalo, autoriser les notifications et
choisir les bannières, l’écran verrouillé et les sons souhaités. Pour un
séjour configuré à 10 minutes, iOS répète le rappel local toutes les
10 minutes sans connexion et sans réveiller Flutter à chaque échéance.
Un suivi enregistré sur un autre téléphone ne modifie les rappels qu’après
synchronisation. Voir les [règles de programmation](features/alerts.md#rappels-de-visite-sur-android-et-iphone)
pour la première échéance et les limites du téléphone.

## Autres déclarations techniques

- Sur iOS, Bonjour publie et recherche le service `_lopitalo._tcp`.
  `NSAllowsLocalNetworking` autorise les connexions locales prévues par
  l’application. Le protocole de partage assure le chiffrement des échanges.
- L’habilitation `aps-environment` relie l’application signée à Apple Push
  Notification service (APNs). Le fichier source indique `development`.
  Vérifier l’habilitation de la version effectivement signée pour les essais
  en distribution. Un fichier de configuration Firebase ne prouve pas que
  la clé APNs correspondante est enregistrée côté Firebase.
- Sur Android, Internet et l’état du réseau servent à planifier les échanges.
  Le multicast Wi-Fi sert à la découverte locale. Le récepteur de démarrage
  permet de rétablir les rappels programmés après un redémarrage ou une mise
  à jour. Android peut désactiver un canal de notification indépendamment
  de l’autorisation générale.
- Les orientations, la gestion des fenêtres, la fréquence d’affichage et
  les périphériques de saisie sont des réglages d’interface. Ils n’accordent
  aucun droit de consultation des dossiers.

## Du résultat d’examen à la bannière

1. Après ouverture de session, Lopitalo demande l’autorisation système.
   Sur iOS, il attend aussi le jeton APNs. Le SDK Firebase enregistre
   l’installation et fournit son identifiant FID. Le champ technique
   `push_token` transporte ce FID dans la requête signée de synchronisation.
   L’identifiant reste côté serveur dans `private.push_devices`, en dehors
   du journal partagé. Une chaîne vide dissocie l’installation à la prochaine
   synchronisation après déconnexion ou refus. Hors connexion, la vérification
   locale de la session empêche l’affichage.
2. Lorsque les envois sont autorisés, l’ajout d’un résultat crée une tâche par
   appareil éligible du demandeur. Le serveur vérifie à nouveau les droits
   avant l’envoi. Une tâche expire après une heure. Les erreurs temporaires
   sont reprises à l’occasion d’un échange ultérieur après deux minutes.
3. Firebase transporte un signal silencieux, sans donnée clinique ni identité.
   L’application synchronise ses données, vérifie le destinataire, puis affiche
   une bannière générique. Une session verrouillée attend le déverrouillage.
   Les rappels de sortie et de suivi restent programmés localement.
4. Si le système suspend l’application ou retarde le signal, la synchronisation
   ordinaire peut retrouver le résultat au retour dans Lopitalo. L’arrêt forcé
   peut nécessiter une réouverture manuelle.

### État du déploiement et contrôles sans envoi

La migration `20261215200000_targeted_lab_push.sql` installe un interrupteur
privé désactivé. Aucun résultat enregistré pendant la désactivation ne crée
de tâche à envoyer plus tard. L’activation requiert aussi, dans les secrets
de la fonction Edge, `LOPITALO_PUSH_ENABLED` et `LOPITALO_FCM_SERVICE_ACCOUNT`.
Ce dernier contient le compte de service autorisé à envoyer des messages
FCM HTTP v1. Il ne doit jamais être placé dans le dépôt ni dans l’application.
La configuration APNs du projet Firebase doit être vérifiée avant un essai
sur iPhone. Aucun de ces contrôles locaux ne confirme la livraison réelle.

- `deno test supabase/functions/sync` utilise une clé fictive et un transport
  simulé, sans autorisation réseau.
- `supabase/tests/targeted_lab_push_checks.sql` utilise des comptes fictifs
  dans une transaction annulée. L’essai du ciblage n’appelle jamais Firebase.
- Les tests Flutter couvrent la réception en arrière-plan avec un adaptateur
  simulé, le verrouillage, la révocation et les doublons.

## Comment vérifier un push ciblé après autorisation d’un envoi réel

1. Utiliser deux comptes fictifs A et B sur des appareils distincts. Autoriser
   les notifications et vérifier le canal Android ou le mode Concentration iOS.
2. Créer une demande avec A, puis enregistrer son résultat depuis un compte
   habilité. Vérifier que la synchronisation serveur a accepté l’écriture.
3. Vérifier que seul le téléphone de A reçoit le message, sans contenu clinique.
   Vérifier séparément la réception au premier plan, en arrière-plan et après
   fermeture normale. Un envoi accepté par Firebase ne prouve pas l’affichage.
4. Ouvrir le message et vérifier que le résultat apparaît après synchronisation,
   sans double alerte. Répéter après déconnexion et révocation de A.
5. Distinguer les essais de transport des essais locaux. Une notification
   programmée, une injection par le simulateur ou un test envoyé directement
   à un jeton ne suffit pas à valider le ciblage par le serveur.

Une alerte urgente ne doit jamais reposer uniquement sur la réception d’un push.
Un téléphone hors réseau, une application arrêtée de force ou des restrictions
système peuvent empêcher une livraison immédiate.

## Références

- [Identifiants d’installation Firebase pour Flutter](https://firebase.google.com/docs/cloud-messaging/flutter/get-started)
- [Ciblage HTTP v1 par FID](https://firebase.google.com/docs/cloud-messaging/migrate/tokens-to-fids)

- [Modes d’arrière-plan iOS](https://developer.apple.com/documentation/bundleresources/information-property-list/uibackgroundmodes)
- [Livraison des notifications silencieuses par Apple](https://developer.apple.com/documentation/usernotifications/pushing-background-updates-to-your-app)
- [Configuration de Firebase Cloud Messaging pour Flutter](https://firebase.google.com/docs/cloud-messaging/flutter/client)
- [Réception des messages avec Flutter](https://firebase.google.com/docs/cloud-messaging/flutter/receive)

## Diagnostic d’un refus sur simulateur

Si `simctl push` renvoie `UNErrorDomain 2003` avec « Source is not authorized »,
vérifier l’état de l’autorisation sur le simulateur. L’état `notDetermined`
signifie que la personne n’a pas encore répondu à une demande. Il ne signifie
pas qu’elle a refusé. La version avec Firebase demande l’autorisation après ouverture de session.
Sur une ancienne version, elle peut attendre un premier rappel de sortie ou
un résultat à afficher.

La commande suivante injecte une bannière de test dans un simulateur démarré.
Si plusieurs simulateurs sont actifs, remplacer `booted` par l’identifiant
de celui à vérifier. Elle ne contacte ni Firebase ni APNs.

```sh
printf '%s' '{"aps":{"alert":{"title":"Lopitalo","body":"Test local de réception"}}}' |
  xcrun simctl push booted com.youngsolver.lopitalo -
```

## Notifications absentes en version de publication — 17 décembre 2026

**Symptôme** : aucune notification sur Android (rappels de suivi, sorties
prévues, résultats d'examens) dans l'application installée, alors que tout
fonctionnait en mode débogage.

**Cause** : l'icône des notifications `ic_stat_lopitalo` n'est nommée que depuis
Dart (`AndroidInitializationSettings('ic_stat_lopitalo')`). La compilation de
publication retire les ressources qu'aucun code natif n'utilise : l'icône était
absente des APK de publication. `flutter_local_notifications` refuse alors toute
notification, immédiate ou programmée :
`PlatformException(invalid_icon, The resource ic_stat_lopitalo could not be found…)`.
Les erreurs étaient absorbées par les blocs, donc invisibles pour l'utilisateur.

**Correction** : `android/app/src/main/res/raw/keep.xml` garde l'icône
(`tools:keep`). Vérifié avec une version de publication x86_64 sur émulateur :
avant correction, les deux essais échouent avec `invalid_icon` ; après, la
notification immédiate s'affiche et le rappel programmé sonne et se répète, avec
l'icône. Le test `test/core/notifications/android_kept_resources_test.dart`
échoue si une icône nommée dans le code n'est pas listée dans `keep.xml`.

**À retenir** : toute nouvelle ressource Android appelée seulement par son nom
depuis Dart (icône, son de notification) doit être ajoutée à `keep.xml`. Un essai
en mode débogage ne suffit pas : vérifier les notifications sur une version de
publication.

Les signaux distants (Firebase) restent désactivés côté serveur
(`private.push_settings.enabled = false`, aucun envoi en attente). Les
notifications de résultats viennent donc de la synchronisation : application
ouverte, retour au premier plan, ou tâche de fond environ toutes les 15 minutes.
