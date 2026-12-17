import 'package:flutter/widgets.dart';

import '../../themes/app_diemens.dart';
import '../icons/app_icon.dart';
import 'app_link_button.dart';

/// Lien « + Ajouter… » sous une liste.
class AddLink extends StatelessWidget {
  const AddLink({super.key, required this.label, this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    // Le lien a déjà 8 de marge ; sa zone tactile fait 48 de haut.
    padding: const EdgeInsets.symmetric(horizontal: AppDimens.space8),
    child: Align(
      alignment: Alignment.centerLeft,
      // Largeur du texte : le lien reste à gauche, sous la liste.
      child: IntrinsicWidth(
        child: AppLinkButton(
          label: label,
          icon: AppIcons.add,
          onPressed: onPressed ?? () {},
        ),
      ),
    ),
  );
}
