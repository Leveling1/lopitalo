import 'package:flutter/widgets.dart';

import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';

/// Champ de formulaire : libellé, contenu, aide.
///
/// L'aide passe en rouge et en gras si [error] : la valeur sort de la norme
/// ou n'est pas valable.
class AppField extends StatelessWidget {
  const AppField({
    super.key,
    required this.label,
    required this.child,
    this.hint,
    this.error = false,
    this.required = false,
  });

  final String label;
  final Widget child;
  final String? hint;
  final bool error;

  /// Ajoute un astérisque rouge après le libellé.
  final bool required;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          TextSpan(
            text: label,
            children: [
              if (required)
                TextSpan(
                  text: ' *',
                  style: t.fieldLabel.copyWith(color: context.palette.urgent),
                ),
            ],
          ),
          style: t.fieldLabel,
        ),
        const SizedBox(height: AppDimens.space6),
        child,
        if (hint != null) ...[
          const SizedBox(height: AppDimens.space6),
          Text(hint!, style: error ? t.hintError : t.hint),
        ],
      ],
    );
  }
}

/// Deux éléments côte à côte, de même largeur.
class TwoColumns extends StatelessWidget {
  const TwoColumns({
    super.key,
    required this.left,
    required this.right,
    this.gap = AppDimens.space12,
  });

  final Widget left;
  final Widget right;
  final double gap;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: left),
      SizedBox(width: gap),
      Expanded(child: right),
    ],
  );
}

/// Pile de champs espacés régulièrement (`.fs` des maquettes).
class FormStack extends StatelessWidget {
  const FormStack({
    super.key,
    required this.children,
    this.gap = AppDimens.formGap,
    this.padding = const EdgeInsets.all(AppDimens.space16),
  });

  final List<Widget> children;
  final double gap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) SizedBox(height: gap),
          children[i],
        ],
      ],
    ),
  );
}
