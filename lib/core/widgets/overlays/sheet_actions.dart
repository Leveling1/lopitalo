import 'package:flutter/widgets.dart';

import '../../themes/app_diemens.dart';

/// Boutons au bas d'une feuille ou d'un dialogue : même largeur, côte à côte.
class SheetActions extends StatelessWidget {
  const SheetActions({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppDimens.space4),
    child: Row(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(width: AppDimens.space12),
          Expanded(child: children[i]),
        ],
      ],
    ),
  );
}
