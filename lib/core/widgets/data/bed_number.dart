import 'package:flutter/widgets.dart';

import '../../themes/app_theme.dart';

/// Numéro de lit, en chiffres à chasse fixe.
class BedNumber extends StatelessWidget {
  const BedNumber(this.label, {super.key, this.fontSize, this.width});

  final String label;

  /// Taille du texte (par défaut : celle des listes).
  final double? fontSize;

  /// Largeur fixe, pour aligner les noms dans une liste.
  final double? width;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      label,
      style: context.text.bed.copyWith(fontSize: fontSize),
      maxLines: 1,
      softWrap: false,
    );
    return width == null ? text : SizedBox(width: width, child: text);
  }
}
