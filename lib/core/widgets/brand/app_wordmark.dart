import 'package:flutter/widgets.dart';

import '../../themes/app_theme.dart';
import '../lopitalo_name.dart';

/// Nom « Lopitalo » dessiné (L du logo, o final orange), à la taille [size].
class AppWordmark extends StatelessWidget {
  const AppWordmark({super.key, required this.size, this.onDark = false});

  final double size;

  /// Lettres blanches, sur l'aplat bleu ciel.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return LopitaloName(
      style: context.text.headlineMedium.copyWith(
        fontSize: size,
        color: onDark ? p.onDark : p.ink,
      ),
    );
  }
}
