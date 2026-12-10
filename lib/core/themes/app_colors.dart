import 'package:flutter/material.dart';

/// Palette de Lopitalo (direction E : bleu ciel, blanc, orange).
///
/// Règle de contraste : sur [sky] et [orange], le texte est toujours [navy].
/// Le blanc n'y atteint pas 4,5:1. Voir DESIGN.md.
class AppColors {
  AppColors._();

  // Marque
  /// Bleu ciel : icône, barre d'app, grands aplats. Texte dessus : [navy].
  static const Color sky = Color(0xFF2BA3E3);

  /// Orange : action principale, badges, rond du logo. Texte dessus : [navy].
  static const Color orange = Color(0xFFFF7A1A);

  /// Blanc : fond de l'application.
  static const Color white = Color(0xFFFFFFFF);

  // Texte
  /// Bleu marine : texte principal, mode sombre.
  static const Color navy = Color(0xFF0B2E4F);

  /// Texte secondaire (6,5:1 sur blanc).
  static const Color textSecondary = Color(0xFF46607A);

  /// Bleu lien : liens et texte bleu sur fond blanc (5,4:1).
  static const Color link = Color(0xFF0A6FB0);

  // Surfaces
  /// Ciel clair : cartes, surfaces, sélection.
  static const Color skyLight = Color(0xFFE6F5FD);

  /// Orange très clair : mise en avant douce.
  static const Color orangeLight = Color(0xFFFFF1E6);

  /// Bordures et séparateurs.
  static const Color border = Color(0xFFCFE6F5);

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
}
