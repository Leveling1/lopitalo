# Navigation et choix du service

La barre du bas du téléphone et de la tablette en portrait affiche, dans cet
ordre : **Accueil, Services, Personnel, Patients**. Le rail de la tablette reprend
ces quatre entrées. Les alertes s'ouvrent avec la cloche de `MainTopBar`, également
sur ordinateur. L'écran des alertes dispose d'un retour.

L'onglet Services (`/services`) utilise la feature `ward`, sans nouvelle feature.
Il affiche uniquement les services de soins accessibles au compte. Le nombre de
lits libres exclut les lits occupés, indisponibles, archivés ou supprimés, ainsi
que ceux des salles archivées ou supprimées.

`WardServiceSelected` passe par `SelectWardService` et le repository local. Le
choix est vérifié par identifiant, puis conservé dans `ClinicalContext.unitId`.
Le bloc charge le plan avant d'annoncer le succès ; l'écran ouvre alors `/ward`.
Le libellé de la session reflète ce choix sans refaire de recherche par nom.
Le lit proposé pour une admission est effacé lors du changement de service.

Le plan et ses sous-écrans appartiennent à l'entrée Services. Les actions sur
les lits réutilisent les écrans et use cases existants. Les noms de services,
salles et lits restent issus des données locales de l'établissement.
