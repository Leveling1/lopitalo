import 'package:flutter/widgets.dart';

import '../../animations/press/pressable.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';

/// Question suivie d'un lien juste en dessous (« Déjà un compte ? » /
/// « Se connecter »).
///
/// Le lien est collé à la question ; les deux lignes forment une seule zone
/// tactile d'au moins 48 dp de haut.
class LinkPrompt extends StatelessWidget {
  const LinkPrompt({
    super.key,
    required this.question,
    required this.label,
    required this.onPressed,
  });

  final String question;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return Pressable(
      onTap: onPressed,
      semanticLabel: '$question $label',
      builder: (context, _) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppDimens.minTouchTarget),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(question, style: t.subtitle, textAlign: TextAlign.center),
            Text(
              label,
              style: t.link.copyWith(color: context.palette.link),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
