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
    padding: const EdgeInsets.symmetric(
      horizontal: AppDimens.space16,
      vertical: AppDimens.space4,
    ),
    child: Align(
      alignment: Alignment.centerLeft,
      child: AppLinkButton(
        label: label,
        icon: AppIcons.add,
        dense: true,
        onPressed: onPressed ?? () {},
      ),
    ),
  );
}
