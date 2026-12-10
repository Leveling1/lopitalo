# Feature `lab`

*Code : `lib/features/lab/` · Index : [README.md](README.md) · Règles de code : [AGENTS.md](../../AGENTS.md)*

**Rôle** : faire le lien entre les services de soins et le **laboratoire**.

**Ce qu'elle fait**

*Côté service de soins*
- **Demander un ou plusieurs examens** pour un patient, et les marquer **urgents** si besoin.
- Suivre l'état de chaque demande : demandé, **reçu par le labo**, résultat disponible.
- **Examens en attente** : liste des examens du service qui n'ont pas encore de résultat.

*Côté laboratoire*
- **File des demandes** de tous les services, **urgentes en premier**.
- Marquer une demande comme reçue.
- **Saisir le résultat**. Seul un laborantin peut le faire.

*Automatiquement*
- Tant qu'un examen **urgent** n'a pas de résultat, le labo reçoit un **rappel toutes les 10 minutes** (via `alerts`).
- Quand le résultat est saisi, **les médecins du patient sont prévenus** (via `alerts`).

**Écrans** : demande d'examen, examens d'un patient (onglet de la fiche patient), examens en attente du service, file du laboratoire, saisie d'un résultat.

**Données** : `ExamRequest` (séjour, examen demandé, urgent ou non, demandeur, date, statut, résultat, laborantin, date du résultat).

**Use cases** : `RequestExam`, `MarkExamReceived`, `EnterExamResult`, `GetPendingExams`, `GetLabQueue`, `GetPatientExams`.

**Qui peut s'en servir** : MD, MCS, Superviseur, Médecin, Médecin interne pour demander. **Laborantin** pour la file et les résultats.

**Dépend de** : `patients`. **Utilisée par** : `ward` (badge), `handover`, `alerts`.

> **À préciser** : un résultat est-il un texte libre, ou des valeurs en chiffres (une glycémie du labo pourrait alors alimenter les courbes) ?
