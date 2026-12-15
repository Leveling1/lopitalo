# Lopitalo — Ce qui est fait et ce qui reste à faire

État du dépôt examiné le **15 décembre 2026**.

Ce document couvre l'application et ses principaux chantiers techniques. Il se
fonde sur le code, les tests présents et les documents spécialisés. Il inclut
les modifications locales en cours : **présent dans le dépôt ne signifie pas
committé, déployé ou validé sur téléphone**. Aucun pourcentage d'avancement
n'est donné, car le périmètre final n'est pas entièrement arrêté.

## 1. Vue d'ensemble

Le socle de suivi des patients hospitalisés est implémenté : admission,
dossier, constantes, laboratoire, transmissions, lits, alertes, personnel,
paramètres et audit utilisent la base locale. Les échanges entre appareils et
la synchronisation serveur ont également leur implémentation.

Les principaux travaux restants concernent les alarmes système encore
absentes, la mise en service et la validation des push distants, le web,
les exports et impressions, la purge des données et la modularité complète.
La validation sur appareils réels reste distincte de la réussite des tests.

Dans les tableaux, **fait** signifie qu'un parcours et son traitement sont
présents dans le code ; **partiel** indique une limite fonctionnelle précise ;
**à valider** indique un comportement dont la validation terrain n'est pas
établie par cet examen.

## 2. Fonctionnalités réalisées

| Domaine | Ce qui est fait | Limite ou suite |
| --- | --- | --- |
| Démarrage et présentation | Logo animé, présentation initiale et orientation selon l'état de l'appareil et de la session. | Ne constitue pas une validation des builds sur toutes les plateformes. |
| Installation de l'établissement | Assistant, modèle initial ajustable, création de l'établissement et du propriétaire, services, rôles et catalogues. | Le parcours principal passe par le serveur ; seule la primitive de création locale est autonome hors ligne. |
| Connexion et activation | Connexion locale par identifiant et mot de passe, activation par code, restauration de session, verrouillage manuel et déverrouillage par le téléphone. Amorçage distant du propriétaire et invitation du personnel sur appareil neuf. | Un téléphone est lié à un compte. L'invitation distante nécessite Internet ; l'enrôlement local est un autre parcours. |
| Personnel | Création, recherche et filtres, changement de rôle et de services, suspension/réactivation, codes d'activation et partage par les applications du téléphone. | La publication d'invitations distantes est réservée au propriétaire authentifié côté serveur. |
| Patients | Admission, recherche, filtres, dossier, correction d'identité et du séjour, suivi clinique, priorité, sortie et archives. | Le parcours documenté porte principalement sur les séjours hospitaliers ; un circuit autonome de consultation ambulatoire n'est pas identifié. |
| Pédiatrie | Date de naissance, accompagnant et rubriques pédiatriques, enregistrés avec l'admission et affichés dans le dossier. | Formulaire spécialisé ; cela ne réalise pas un générateur général de formulaires personnalisables. |
| Constantes | Saisie, validation, valeurs anormales, historique, courbes et paramètres proposés selon le profil du service du séjour. Tension systolique/diastolique associée. | Le profil de surveillance est configurable dans les données, sans écran dédié complet. |
| Services, salles et lits | Plan des lits, occupation et priorités, changement de lit, indisponibilité, création/modification des services et gestion des salles/lits. | Une salle occupée ne peut pas être supprimée ; les identifiants et historiques sont conservés. |
| Laboratoire | Catalogue recherchable, demande d'examens, file de travail, urgence, réception d'échantillon, saisie et consultation des résultats et de leur évolution. | Les alarmes système répétées des demandes urgentes restent à développer. |
| Transmissions et relève | Notes, tâches, échéances personnalisées, réalisation des tâches, surveillance et relève de garde. | Les rappels visibles dans l'application ne disposent pas tous d'une alarme système. |
| Accueil | Tableaux de bord soignant, laboratoire et direction calculés depuis SQLite ; ouverture du dossier ou de la demande concernée. | Les indicateurs dépendent des informations déjà reçues localement. |
| Alertes dans l'application | Patients non vus, sorties prévues/dépassées, examens urgents, résultats et rappels ; ouverture, traitement et report. | Le traitement et le report sont locaux au compte et à l'appareil. |
| Notifications locales | Programmation des sorties, rappels périodiques des patients non vus sur Android/iOS, notification des résultats au demandeur avec contrôle de session et prévention des doublons. | Autorisations, restrictions système, budget iOS et données déjà synchronisées limitent l'affichage ; voir la section 4. |
| Paramètres | Services, salles/lits, priorités et délais, rôles/permissions, heures de garde et taille du texte. Actualisation des écrans et droits après modification. | Tous les éléments du modèle de configuration ne disposent pas d'un éditeur dans l'interface. |
| Audit | Historique des modifications et ouvertures de dossiers, auteurs/appareils, filtres par compte, patient, séjour et période, contrôles de droits. | Les consultations par onglet, exports et impressions ne sont pas instrumentés. |

Références : [fiches des fonctionnalités](features/README.md),
[inscription de l'établissement](inscription-etablissement.md),
[activation du personnel](activation-personnel.md),
[paramètres](parametres.md), [contexte clinique](contexte-clinique.md).

## 3. Fondations et synchronisation réalisées

| Chantier | État constaté |
| --- | --- |
| Stockage local | SQLite chiffré, migrations, séparation par établissement et stockage sécurisé des clés sur les plateformes natives. Les lectures et écritures cliniques passent par le local. |
| Journal des modifications | Écritures transactionnelles avec `LocalWriter`, opérations signées Ed25519, horloge HLC et versions par champ. |
| Droits | Permissions et périmètres, contrôle des routes/actions et relecture de la session après changement de droits. |
| Partage local | Enrôlement par QR et Wi-Fi, découverte de pairs, échanges chiffrés du journal, vérification des signatures et QR de secours fragmentés. Le partage local n'est pas disponible sur le web. |
| Revue de versions | État réel lu dans SQLite, comparaison des valeurs et choix créant une nouvelle opération signée. La revue reste locale ; elle ne prouve pas une concurrence causale. |
| Synchronisation serveur | Contrat Dart `SyncBackend`, adaptateur Supabase, lots paginés, reçus persistants, curseurs, reprise, vérification des opérations et contrôle des appareils. |
| Automatisation de la synchronisation | Boucle lorsque l'application tourne, travaux natifs Android/iOS et actualisation manuelle des pages. La cadence en arrière-plan reste choisie par le système. |
| Numéro de dossier | Numéro provisoire hors ligne ; attribution définitive par le serveur. Un appareil sans échange serveur ne reçoit pas le numéro définitif par le seul journal P2P. |
| Serveur existant | Migrations, fonction Edge et tests SQL/TypeScript présents. Le document backend rapporte un déploiement le 13 décembre et des corrections ultérieures ; aucun déploiement distant n'a été vérifié ou effectué pour cet état des lieux. |
| Tests automatisés | Tests de stockage, use cases, blocs, écrans critiques, échanges locaux, backend, notifications et droits présents. Leur résultat lors de cet examen est indiqué en section 7. |

Références : [partage local](partage-local.md),
[synchronisation backend](synchronisation-backend.md),
[code de synchronisation](../lib/features/sync/),
[base locale](../lib/core/database/).

## 4. Ce qui est partiel ou reste à développer

| Chantier | Déjà présent | Travail restant |
| --- | --- | --- |
| Alarmes des examens urgents et rappels personnalisés | Calcul, affichage et actions dans l'application. | Programmer leurs notifications système Android/iOS et vérifier annulation, report, déconnexion et fonctionnement hors ligne. |
| Push distants des résultats | Réception Firebase, réveil pour synchroniser, ciblage serveur des appareils du demandeur, file d'envoi et tests simulés. | Confirmer le déploiement de cette version, les secrets et la configuration APNs, puis activer et tester le circuit complet. Les envois sont désactivés par défaut ; aucun envoi réel n'est fait pour ce document. |
| Préférences son/vibration | Préférences locales conservées par appareil. | Vérifier leur effet pour chaque type de notification ; leur enregistrement ne garantit pas un son en mode silencieux. |
| Installation entièrement hors ligne | Primitive locale de création d'établissement et enrôlement Wi-Fi. | Si ce parcours est retenu, exposer une installation initiale autonome : l'assistant principal actuel appelle le serveur. |
| Invitations par les autres administrateurs | Création locale des comptes et enrôlement local. | Permettre la publication distante aux administrateurs autorisés autres que le propriétaire, avec une authentification serveur adaptée. |
| Application web | Connexion SQLite WebAssembly et interface Flutter prévues. | Ajouter `web/sqlite3mc.wasm`, absent du dépôt, et valider l'ouverture de la base. Le code utilise actuellement une base en mémoire : aucune persistance durable web n'est réalisée. |
| Exports et impressions | Contextes de journalisation prévus dans le modèle. | Développer les parcours d'export/impression et leurs contrôles et traces. Aucun module `reports` n'est présent. |
| Audit détaillé des consultations | Ouverture de dossier tracée avec regroupement temporel. | Instrumenter les changements d'onglet et les futures actions d'export/impression. |
| Conservation et purge | Suppression logique et journal conservant les modifications. | Réaliser la politique de purge automatique des anciens dossiers annoncée dans les exigences de sécurité. |
| Modules activables | Features séparées et configuration `establishment_modules` stockée. | Implémenter les descripteurs `AppModule`, le montage conditionnel des routes, menus et dépendances, et vérifier qu'un module désactivé n'affecte pas les autres. |
| Paramétrage complet | Catalogues, champs personnalisés et profils stockés ; quelques écrans d'édition. | Fournir les éditeurs manquants si retenus : formulaires dynamiques génériques, profils de surveillance, modèles et administration de plateforme. |
| Backend propriétaire | Contrat de transport indépendant du fournisseur. | Développer le backend de remplacement et son adaptateur ; Supabase reste le backend fourni actuellement. |
| Fonctionnalités futures | Mentionnées comme pistes dans l'architecture. | Pharmacie, imagerie et consultations dédiées ne sont pas des features implémentées. Leur priorité et leur périmètre restent à décider. |

Références : [alertes](features/alerts.md),
[autorisations et notifications](autorisations-et-notifications.md),
[architecture modulaire](architecture-modulaire.md),
[connexion web](../lib/core/database/connection/connection_web.dart).

## 5. Ce qui reste à valider sur appareils

Ces contrôles doivent utiliser uniquement des comptes et dossiers fictifs.
Leur absence de validation dans cet examen ne signifie pas que le code est absent.

- **Fonctionnement hors ligne** : admission, constantes, laboratoire, relève et
  réglages, puis fermeture/réouverture sans perte de saisie.
- **Échanges entre deux téléphones** : enrôlement, Wi-Fi sans Internet, QR de
  secours, interruption/reprise, modifications simultanées et convergence.
- **Serveur** : files d'opérations réelles, coupures, changement de réseau,
  arrêt du processus, reprise et numéros définitifs sur chaque appareil.
- **Notifications Android et iOS** : premier plan, arrière-plan, fermeture,
  redémarrage, autorisation refusée, canaux désactivés, mode silencieux ou
  Concentration, changement de droits et déconnexion. Vérifier le budget iOS.
- **Push ciblés** : résultat demandé par un compte A, absence de notification
  pour B, réception effective sur les appareils autorisés de A et absence de
  doublon après synchronisation. Un transport simulé ne valide pas la livraison.
- **Sécurité** : protection des captures, stockage des clés, révocation,
  isolation entre établissements et cohérence entre exigences et comportement.
  En particulier, `lockIfIdle()` renvoie actuellement `false` : le verrouillage
  automatique par inactivité ne doit pas être présenté comme réalisé.
- **Téléphone Android d'entrée de gamme** : fluidité des listes et graphiques,
  recherche, temps d'ouverture, volume du journal, mémoire et batterie.
- **Interface** : téléphone, tablette et ordinateur, grands textes et parcours
  critiques. Les maquettes V3 ne sont plus une référence générale selon `AGENTS.md`.

## 6. Documentation à remettre en cohérence

Certains documents décrivent un état antérieur. Pour les sujets ci-dessous,
se référer aux documents spécialisés récents et au code :

| Document | Passage dépassé ou incomplet |
| --- | --- |
| [Suivi hors ligne](reste-a-faire-hors-ligne.md) | Annonce encore la synchronisation serveur et toutes les alarmes système comme restant à raccorder ; mentionne iOS jamais compilé et les maquettes V3 comme référence. Ces indications historiques ne suffisent plus à décrire l'état actuel. |
| [Modèle de données](modele-de-donnees.md) | En-tête encore au schéma SQLite v2 et synchronisation serveur annoncée absente ; la synchronisation backend utilise déjà une migration locale v3. |
| [Sécurité](securite.md) | Section 16 annonce encore aucune alarme système et aucun raccordement du journal serveur. Les autres exigences de sécurité restent à vérifier une par une. |
| [Analyse technique](analyse-technique.md) | Un passage annonce le transport serveur non raccordé, alors qu'une section ultérieure décrit son implémentation. |
| [Accueil](features/home.md) | Mention du journal serveur non raccordé, en décalage avec la fiche synchronisation et son implémentation. |
| [Index des features](features/README.md) | Pas de fiches propres à `onboarding` et `establishment`, pourtant présentes dans le code ; l'installation est décrite dans les documents transversaux. |

Ce nouvel état des lieux ne vaut pas validation de toutes les exigences décrites
ailleurs. Les décisions de produit encore ouvertes doivent être confirmées avant
de transformer ces pistes en engagements de version.

## 7. Vérifications de cet état des lieux

Vérifications effectuées le 15 décembre 2026 :

- `dart format --output=none .` : 771 fichiers examinés ; 26 fichiers de
  dépendances générées sous `build/` seraient reformatés. Aucun fichier n'a été
  réécrit et aucun écart de format n'est signalé hors de `build/`.
- `flutter analyze` : 164 diagnostics de niveau info, aucune erreur ni warning.
  La commande retourne néanmoins un code non nul en raison de ces informations.
- `flutter test` : **675 tests réussis**.
- Aucun fichier Dart de `lib/**/presentation/` ne dépasse 300 lignes.
- Tous les liens locaux de ce document pointent vers une cible existante.

Cette intervention ajoute uniquement ce document et ne déploie aucun service.
Les modifications déjà présentes dans le dépôt ont été conservées.
