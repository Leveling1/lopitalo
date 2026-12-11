# Product

<!-- impeccable:product-schema 1 -->

## Platform

adaptive

## Users

Personnel hospitalier d'un hôpital général en milieu rural (RDC, heure de Kinshasa) : Médecin Directeur, Médecin Chef de Staff, superviseurs, médecins, médecins internes, infirmiers, laborantins. Chacun a son propre téléphone (surtout Android d'entrée de gamme). Ils utilisent l'app debout, entre deux lits, pendant la visite ou la garde, souvent d'une main, parfois la nuit. Les patients n'utilisent jamais l'app.

## Product Purpose

Suivre les patients hospitalisés d'un service : occupation des lits, priorité de chaque patient, signes vitaux et glycémie, transmissions de garde, examens de laboratoire, date de sortie prévue. Remplace le papier et un POC web. Réussite : chaque soignant sait en quelques secondes qui doit être vu, ce qui est urgent et ce qui manque, même sans réseau.

## Positioning

Fonctionne entièrement hors ligne : les téléphones partagent les données entre eux sur un Wi-Fi local sans matériel en plus, puis avec le serveur quand internet revient. Les alarmes (patient non vu, examen urgent, sortie dépassée) sont générées sur le téléphone.

## Operating Context

- Réseau rare ou absent ; téléphones d'entrée de gamme, batterie limitée.
- Relève de garde (transmissions), visite des lits, laboratoire qui reçoit des demandes de tous les services.
- Structure de l'hôpital (services, salles, lits, rôles) configurée à l'installation : l'app doit servir d'autres hôpitaux.
- Hôpital pilote : chirurgie, médecine interne, pédiatrie, gynéco-obstétrique, laboratoire.

## Capabilities and Constraints

- Features : splash, auth, home, users, ward, patients, vitals, handover, lab, alerts, audit, sync (voir docs/features/).
- Priorités patient : Standard, À surveiller, Prioritaire. Délai d'alarme « non vu » réglé par patient.
- Examen urgent : rappel au labo toutes les 10 min jusqu'au résultat.
- Thème clair uniquement en V1.
- Ouvert : qui reçoit l'alarme « patient non vu » ; format des résultats de labo (texte ou valeurs).

## Brand Commitments

- Nom « Lopitalo » et logo existant (monogramme Lo, `lib/core/widgets/lopitalo_logo.dart`, splash animé).
- Police Atkinson Hyperlegible (Next et Mono), choisie pour la lisibilité.
- Style demandé par l'équipe : clair, minimaliste, extrêmement formel, intuitif, sobre. Peu de couleur : le logo et **un seul accent (bleu)** ; le reste en noir, gris, blanc. Les couleurs de priorité servent uniquement à signaler l'urgence.

## Evidence on Hand

Aucune donnée réelle utilisable : toute donnée de démonstration (noms, diagnostics) est fictive et doit l'être. Le POC contenait des données réelles de patients, à ne jamais reprendre.

## Product Principles

1. Ce qui est urgent se voit en premier ; le reste se tait.
2. Une action fréquente = un geste, d'une main.
3. L'état hors ligne et la synchronisation sont toujours visibles, jamais bloquants.
4. Rien n'est propre à un hôpital : services, salles et rôles sont des données.

## Accessibility & Inclusion

Lisibilité en mouvement et sous mauvaise lumière : texte large, contrastes forts, zones tactiles d'au moins 48 dp, respect du réglage de taille du texte du téléphone. La couleur n'est jamais le seul porteur d'une information (priorité = couleur + libellé).
