# Lopitalo — Analyse initiale

> **Document historique** : analyse du POC et des besoins initiaux, pas un état du code Flutter actuel. Pour l’implémentation au 13 décembre 2026, lire [analyse-technique.md](analyse-technique.md), les [fiches](features/README.md) et le [suivi hors ligne](reste-a-faire-hors-ligne.md).


> **Mise à jour 9 déc.** : les sections 2 (délai), 5 (architecture), 6 (découpage) et 7 (questions) sont **remplacées** par [analyse-technique.md](analyse-technique.md). Décisions : Supabase pour le prototype puis backend à nous, Flutter + Bloc, partage hors ligne entre téléphones.

*Date : 9 décembre 2026. Sources : 9 messages vocaux (transcrits automatiquement, les noms propres peuvent être approximatifs), la capture des 6 besoins, le POC en ligne « Chirurgie · Carnet de stage ».*

---

## 1. Contexte

- **Client** : un hôpital en milieu rural (heure de Kinshasa, RDC). Le POC a été fait par un médecin stagiaire du service de chirurgie, pour son service uniquement. Le **médecin directeur (Dr Pemba, nom à vérifier)** veut l'étendre aux autres services et veut rencontrer la personne qui l'a développé.
- **Utilisateurs** : **uniquement les médecins et médecins stagiaires**. Les patients n'utilisent pas l'application (beaucoup n'ont pas de téléphone).
- **Périmètre** : le suivi des **patients hospitalisés** (pas les consultations), dans 4 départements : chirurgie, médecine interne, pédiatrie, maternité / gynéco-obstétrique.
- **Contrainte n°1** : le réseau est mauvais. L'application doit **fonctionner hors ligne** et se **synchroniser toute seule** quand la connexion revient.
- **Budget** : presque rien. En échange, l'hôpital promet une **recommandation** pour vendre le système à des hôpitaux qui ont les moyens, ou pour obtenir un marché de l'État pour les zones rurales.
- **Vision** : bêta sur la chirurgie → tout l'hôpital → plusieurs hôpitaux → IA de prévention des maladies à partir des données.
- **Méthode** : finir et tester sur la chirurgie d'abord. La médecine interne demande déjà le même outil. L'idée est d'**arrêter de faire un site ChatGPT par service** et d'avoir une seule plateforme.

## 2. Délai

> « le lundi en 8 […] d'ici l'autre week-end, si possible »

Si les vocaux datent d'aujourd'hui (mercredi 9 décembre) : présentation le **lundi 21 décembre 2026**, livraison souhaitée le **week-end des 19-20 décembre**. Il reste **environ 10 jours**. → **La date d'enregistrement des vocaux est à confirmer.**

## 3. Besoins

### Ce qui existe déjà dans le POC (à reprendre)
| Fonction | Détail |
|---|---|
| Plan des lits | 10 salles, 62 lits. Chaque lit est libre ou occupé, avec la priorité, le médecin stagiaire responsable, le diagnostic, et un badge si un examen est en attente. On peut ajouter un lit. |
| Indicateurs | Patients hospitalisés, lits libres, opérés du jour, cas prioritaires |
| Fiche patient | Code ou n° de dossier, âge, médecin stagiaire, admission, intervention, plaintes, diagnostic, conduite à tenir, surveillance, notes de transmission, priorité (Standard / À surveiller / Prioritaire), statut (Hospitalisé / Sorti) |
| Signes vitaux | Plusieurs relevés : tension, pouls, fréquence respiratoire, température, saturation, avec date et heure |
| Examens | Demande, statut (en attente / reçu), résultat |
| Vues | Transmissions de garde, Surveillance et priorités, Examens en attente, Archives |
| Outils | Recherche, filtre par salle, export, impression |

### Nouveaux besoins
| # | Besoin | Ce qu'on a compris |
|---|---|---|
| B1 | **Hors ligne + synchro automatique** | Toute la saisie se fait sans réseau. Les données se synchronisent dès que le réseau revient, et les autres médecins connectés les voient. |
| B2 | **Comptes et rôles** | Connexion obligatoire. Le **médecin stagiaire** est rattaché à son service et ne voit que lui. Le **médecin directeur**, les **médecins chefs de staff** et les **superviseurs** voient tous les services. |
| B3 | **Historique des modifications** | Chaque modification enregistre qui l'a faite et quand. On peut consulter l'historique d'une fiche. |
| B4 | **Alarme patient non vu** | Un patient prioritaire qui n'a pas été vu depuis **30 min** déclenche une notification. On le « voit » en saisissant des signes vitaux. On peut aussi programmer une alarme sur une information. |
| B5 | **Courbes** | Courbes des signes vitaux (température, tension, etc.) et de la **glycémie**, sur tout l'historique du patient. |
| B6 | **Date de sortie prévue** | Pour chaque patient. **Notification** quand la date est dépassée. Visible sur le plan des lits. |
| B7 | **Laboratoire** | Un examen peut être marqué **prioritaire** : **rappel toutes les 10 min** tant que le résultat n'est pas saisi, puis le résultat est **envoyé aux médecins** concernés. |
| B8 | **Applications sur les stores** | Play Store et App Store. Les comptes développeur existent déjà (« on a encore des abonnements qu'on paye »). |
| B9 | **Plusieurs services** | Chirurgie d'abord, puis médecine interne, pédiatrie, maternité, avec les mêmes écrans et des salles et lits propres à chaque service. |

## 4. Problèmes repérés dans le POC

1. **🔴 Données de santé réelles accessibles sans connexion.** Le POC est public (« Accès par lien ») et affiche les noms, diagnostics (y compris sensibles), traitements et résultats. **À faire tout de suite** : mot de passe, données fictives, ou couper le lien.
2. Pas d'identité : l'auteur d'une fiche tape juste son nom, donc on ne peut rien vérifier.
3. Pas de hors ligne : la page interroge le serveur toutes les 15 s et ne marche pas sans réseau.
4. Qualité des données : beaucoup de « Diagnostic à renseigner » et de « MS non attribué », un même patient sur deux lits. Il faut des champs obligatoires et un contrôle des doublons.
5. Le POC est hébergé sur `chatgpt.site`. On ne maîtrise ni l'hébergement, ni les sauvegardes, ni l'endroit où sont stockées les données.

## 5. Architecture proposée

| Brique | Choix proposé | Pourquoi |
|---|---|---|
| Application mobile | **Flutter** (Android en priorité, iOS ensuite) | Un seul code pour les deux stores. Le parc est surtout Android. L'équipe a déjà Flutter. |
| Données et synchro | **Firestore**, avec le cache hors ligne activé | Le hors ligne et la synchro marchent sans rien coder. C'est le plus sûr dans 10 jours. *Option : Supabase + PowerSync, plus propre en SQL mais plus long à mettre en place.* |
| Connexion | Firebase Auth (e-mail ou téléphone) et rôles via des *custom claims* | Les rôles sont vérifiés par les règles de sécurité côté serveur, pas seulement dans l'application. |
| Alarme 30 min et date de sortie | **Notifications locales** programmées sur le téléphone | Elles doivent sonner **même sans réseau**. Une notification envoyée par le serveur n'arriverait pas. |
| Laboratoire (rappels, résultats) | Cloud Functions + **FCM** (notifications push), avec un rappel local en secours | Il faut prévenir d'autres personnes, donc passer par le réseau. |
| Historique | Une sous-collection `historique`, en ajout seul, remplie à chaque modification | Garder la trace de qui a fait quoi. |
| Courbes | `fl_chart` | Courbes multi-séries à partir des relevés. |

**Modèle de données (première version)** : `hopitaux` → `services` → `salles` → `lits` ; `patients` (séjour, lit, priorité, statut, sortie prévue) ; `releves` (signes vitaux et glycémie, auteur, horodatage) ; `examens` (prioritaire, statut, résultat, auteur) ; `utilisateurs` (rôle, service) ; `historique`. On prévoit le niveau `hopitaux` dès maintenant, pour ne pas avoir à tout migrer quand on passera à plusieurs hôpitaux.

**Point de vigilance hors ligne** : deux médecins peuvent modifier la même fiche sans réseau. Il faut éviter les conflits : les relevés et examens sont des **ajouts** (pas de conflit possible), et pour les champs texte, la dernière modification gagne mais l'historique garde l'ancienne version.

## 6. Découpage proposé

**V1 — pour le 19-20 décembre (chirurgie, Android)**
- Connexion et rôles (médecin stagiaire / superviseur)
- Plan des lits, fiche patient, transmissions, surveillance, examens, archives (ce que fait le POC)
- Hors ligne et synchro
- Historique des modifications
- Courbes des signes vitaux et de la glycémie
- Date de sortie prévue et alerte de dépassement
- Alarme 30 min sur les patients prioritaires
- Reprise des données du POC

**V1.1 — janvier**
- Espace laboratoire, rappels toutes les 10 min, notification des résultats
- Médecine interne, pédiatrie et maternité
- Publication sur l'App Store et le Play Store (vérification Apple : prévoir 1 à 2 semaines)
- Export PDF des transmissions

**Plus tard** : plusieurs hôpitaux, tableau de bord de la direction, statistiques, IA de prévention.

> Faire **tout** en 10 jours, laboratoire et iOS compris, est risqué. Pour le 21, on peut viser une démo Android complète sur la chirurgie, à installer en APK ou via un test interne Play Store.

## 7. Questions ouvertes

1. **Date des vocaux** et date exacte de la présentation au Dr Pemba ?
2. **Laboratoire** : est-ce que le personnel du labo aura un compte et saisira les résultats lui-même, ou est-ce le médecin qui recopie ? Les rappels toutes les 10 min vont à qui (le labo ou le médecin) ?
3. **Alarme** : 30 min seulement pour les patients « Prioritaires » ? Quel délai pour « À surveiller » ? Peut-on le régler par patient ?
4. **Date de sortie prévue** : qui la fixe ? Peut-elle changer ? Faut-il des durées types par type d'intervention ?
5. **Téléphones** : chaque médecin stagiaire a-t-il son téléphone ? Android à quel pourcentage ? Y a-t-il des appareils partagés ?
6. **Réseau** : y a-t-il du Wi-Fi à l'hôpital, ou seulement la 3G/4G ? Combien de temps peut-on rester hors ligne ?
7. **Rôles** : liste exacte (infirmiers ? labo ?) et qui crée les comptes ?
8. **Données** : qui en est propriétaire, où les héberger, combien de temps les garder ? Quelle base légale (loi congolaise sur la protection des données) ?
9. **Reprise des données du POC** : peut-on récupérer l'export ? Le code source du POC est-il disponible ?
10. **Organisation** : qui rencontre le Dr Pemba et quand (cf. message « Autre personne ») ? Quel modèle commercial proposer pour la suite ?
