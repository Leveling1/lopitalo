import 'package:flutter/widgets.dart';

import '../../enums/enums.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';

/// Taille d'une étiquette de priorité.
enum PriorityTagSize {
  /// Fiche, panneau de détail.
  regular,

  /// Listes, tableaux.
  small,

  /// Cartes « à voir maintenant » (texte moins appuyé : la raison écrite
  /// porte l'alerte).
  compact,

  /// Cartes du plan des lits (étiquette basse, texte moins appuyé).
  tiny,
}

/// Étiquette de priorité : le nom du niveau, toujours écrit, sur la couleur
/// de son ton (gris, jaune, rouge).
class PriorityTag extends StatelessWidget {
  const PriorityTag({
    super.key,
    required this.label,
    required this.tone,
    this.size = PriorityTagSize.regular,
  });

  final String label;
  final PriorityTone tone;
  final PriorityTagSize size;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    final (bg, fg) = switch (tone) {
      PriorityTone.standard => (p.priorityStandard, p.onPriorityStandard),
      PriorityTone.watch => (p.priorityWatch, p.onPriorityWatch),
      PriorityTone.urgent => (p.priorityUrgent, p.onPriorityUrgent),
    };
    final (height, padding, style) = switch (size) {
      PriorityTagSize.regular => (
        AppDimens.priorityHeight,
        AppDimens.space10,
        t.priority,
      ),
      PriorityTagSize.small => (
        AppDimens.priorityHeightSmall,
        AppDimens.space8,
        t.prioritySmall,
      ),
      PriorityTagSize.compact => (
        AppDimens.priorityHeightTodo,
        AppDimens.space8,
        t.priorityTiny,
      ),
      PriorityTagSize.tiny => (
        AppDimens.priorityHeightTiny,
        AppDimens.space6,
        t.priorityTiny,
      ),
    };
    return Container(
      height: height,
      padding: EdgeInsets.symmetric(horizontal: padding),
      decoration: AppShapes.box(color: bg, radius: AppDimens.radiusSm),
      // Largeur du texte seulement, même dans un parent qui l'étire.
      child: Center(
        widthFactor: 1,
        child: Text(label, style: style.copyWith(color: fg), maxLines: 1),
      ),
    );
  }
}
