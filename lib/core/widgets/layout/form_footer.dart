import 'package:flutter/widgets.dart';

import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';

/// Pied fixé en bas d'un écran de saisie : boutons côte à côte, de même
/// largeur, séparés du contenu par un trait fin.
class FormFooter extends StatelessWidget {
  const FormFooter({
    super.key,
    required this.children,
    this.divider = true,
    this.expand = true,
    this.padding = const EdgeInsets.fromLTRB(
      AppDimens.space16,
      AppDimens.space12,
      AppDimens.space16,
      AppDimens.space16,
    ),
  });

  final List<Widget> children;
  final bool divider;

  /// Les boutons se partagent la largeur.
  final bool expand;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        border: divider
            ? Border(
                top: BorderSide(color: p.line, width: AppDimens.borderThin),
              )
            : null,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: padding,
          child: Row(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) const SizedBox(width: AppDimens.space12),
                expand ? Expanded(child: children[i]) : children[i],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
