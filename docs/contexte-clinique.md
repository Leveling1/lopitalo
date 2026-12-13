# Contexte clinique partagé

`ClinicalContext` partage le service, le dossier et le lit sélectionnés, sans
importer la présentation d'une feature dans une autre.

Depuis l'accueil du laboratoire, `HomeExamOpened` appelle `OpenHomeExam`, vérifie
la permission `lab.result.write` et l'existence d'une demande encore ouverte,
puis conserve son identifiant dans `ClinicalContext.examRequestId`.
L'événement `ClinicalChange.examRequest` réinitialise la saisie précédente dans
`LabBloc`. Le datasource du laboratoire lit cette sélection quand aucune demande
explicite n'est fournie. Une demande explicitement désignée mais terminée ne
fait jamais ouvrir automatiquement un autre examen.

La navigation vers la saisie se fait après le succès du use case. Un échec reste
sur l'accueil et affiche un message. La sélection est effacée à la fermeture de
session avec les autres éléments du contexte. Elle reste en mémoire et n'est
pas synchronisée.

## État partagé et flux

Le contexte reste en mémoire : `unitId`, `patientId`, `admissionId`, `bedId`, `examRequestId`. `changes` est un flux broadcast de `ClinicalChange` : `session`, `unit`, `patient`, `examRequest`, `data`. Le changement effectif d’unité émet `unit`, `openPatient` émet `patient` si le patient ou séjour change, et `openExamRequest` émet `examRequest`. Les datasources annoncent `data` après validation de leurs écritures.

`WatchClinicalChanges` permet aux blocs de relire leurs données ; `clear()` efface toutes les sélections et émet `session`, afin d’oublier les données de la session précédente. Aucun identifiant de ce contexte n’est synchronisé.
