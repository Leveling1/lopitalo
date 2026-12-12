import 'package:flutter/material.dart';

/// Palette de Lopitalo (maquettes validées, page « Version 3 »).
///
/// Ces couleurs ne s'utilisent **jamais** directement dans un écran ou un
/// widget : on passe toujours par le thème (`context.palette`, défini dans
/// `app_theme.dart`). Seul `app_theme.dart` lit ce fichier.
class AppColors {
  AppColors._();

  // Marque
  /// Bleu ciel : icône, onglet actif, illustrations, graphiques.
  static const Color sky = Color(0xFF2BA3E3);

  /// Orange : action principale (texte blanc), pastilles, rond du logo.
  static const Color orange = Color(0xFFFF7A1A);

  /// Blanc : fond de l'application, barres du haut, texte des boutons.
  static const Color white = Color(0xFFFFFFFF);

  // Texte
  /// Bleu marine : texte principal, contours forts, éléments sélectionnés.
  static const Color navy = Color(0xFF0B2E4F);

  /// Texte secondaire (6,5:1 sur blanc).
  static const Color textSecondary = Color(0xFF46607A);

  /// Bleu lien : liens et texte bleu sur fond blanc (5,4:1).
  static const Color link = Color(0xFF0A6FB0);

  /// Texte secondaire sur fond bleu marine ou rouge.
  static const Color textOnDarkMuted = Color(0xFFC9D8E6);

  // Surfaces
  /// Ciel clair : cartes, surfaces, sélection.
  static const Color skyLight = Color(0xFFE6F5FD);

  /// Orange très clair : élément actif du menu latéral.
  static const Color orangeLight = Color(0xFFFFF1E6);

  /// Bordures et séparateurs.
  static const Color border = Color(0xFFCFE6F5);

  /// Contour très léger des cartes flottantes (illustrations).
  static const Color borderSoft = Color(0xFFE3EEF6);

  /// Contour pointillé (ajout, lien entre appareils).
  static const Color borderDashed = Color(0xFF9FC6DE);

  /// Points de page inactifs, poignée des feuilles, interrupteur éteint.
  static const Color dotInactive = Color(0xFFB9CCDD);

  /// Contour des cases à cocher et boutons radio non cochés.
  static const Color controlBorder = Color(0xFF7E97AD);

  /// Libellés des onglets inactifs de la barre du bas.
  static const Color navInactive = Color(0xFF5E7388);

  /// Zone normale grisée des graphiques.
  static const Color chartBand = Color(0xFFEDF1F4);

  /// Jours à venir de la frise du séjour.
  static const Color timelineFuture = Color(0xFF9DB4C8);

  /// Lignes fantômes (squelettes) des illustrations.
  static const Color skeleton = Color(0xFFE8EFF5);

  /// Lignes des mini-téléphones de l'illustration « sans réseau ».
  static const Color miniRow = Color(0xFFF1F6FA);
  static const Color miniRowBar = Color(0xFFD6E3EE);
  static const Color miniRowFlash = Color(0xFFBFE5F8);

  /// Fond de la caméra (scanner de QR code).
  static const Color camera = Color(0xFF0F1C28);

  /// Voile derrière une feuille ou un dialogue (bleu marine à 45 %).
  static const Color scrim = Color(0x730B2E4F);

  /// Ombre des cartes flottantes et des illustrations.
  static const Color shadow = Color(0x1F0B2E4F);

  // Priorités et alarmes
  //
  // Valeurs par défaut. Les niveaux de priorité (nom, couleur, ordre) viennent
  // du profil d'établissement : ces couleurs ne servent que si le profil n'en
  // donne pas.

  /// Standard. Texte dessus : [white].
  static const Color priorityStandard = Color(0xFF5A6475);

  /// À surveiller. Texte dessus : [navy].
  static const Color priorityWatch = Color(0xFFF5B700);

  /// Prioritaire et alarmes. Texte dessus : [white].
  static const Color priorityUrgent = Color(0xFFC8211F);

  /// Fond doux des alertes rouges.
  static const Color urgentLight = Color(0xFFFCE9E8);

  /// Fond doux des alertes jaunes (compte à activer).
  static const Color watchLight = Color(0xFFFFF6D6);

  // États d'un compte ou d'un appareil
  /// Actif, à jour.
  static const Color statusActive = Color(0xFF1E7B4A);

  /// Suspendu, jamais connecté.
  static const Color statusInactive = Color(0xFF8A97A6);
}
