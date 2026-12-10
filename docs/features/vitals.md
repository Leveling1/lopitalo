# Feature `vitals`

*Code : `lib/features/vitals/` · Index : [README.md](README.md) · Règles de code : [AGENTS.md](../../AGENTS.md)*

**Rôle** : enregistrer les signes vitaux et la glycémie, et les montrer en **courbes**.

**Ce qu'elle fait**
- **Saisir un relevé** pour un patient : date et heure, tension (systolique / diastolique), pouls, fréquence respiratoire, température, saturation, **glycémie**. On ne remplit que les valeurs mesurées.
- **Historique** de tous les relevés du séjour, avec leur auteur.
- **Courbes** pour chaque paramètre (température, tension, pouls, glycémie…), sur tout le séjour ou sur une période.
- **Valeurs anormales mises en évidence** (fièvre, tension basse, saturation basse…).
- Saisir un relevé veut dire que **le patient a été vu** : ça remet à zéro son alarme « non vu » (`alerts`).

**Écrans** : saisie d'un relevé, historique et courbes (onglet de la fiche patient).

**Données** : `VitalSigns` (séjour, date, tension, pouls, FR, température, SpO₂, glycémie, auteur).

**Use cases** : `RecordVitals`, `GetVitalsHistory`, `GetLatestVitals`, `GetVitalsChartData`.

**Qui peut s'en servir** : tout le personnel soignant, infirmiers compris.

**Dépend de** : `patients`. **Utilisée par** : `handover` (dernier relevé), `alerts` (patient vu).
