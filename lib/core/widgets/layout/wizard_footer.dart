import 'package:flutter/widgets.dart';
import '../../themes/app_diemens.dart';
import '../buttons/app_button.dart';
import '../buttons/app_link_button.dart';
import 'form_footer.dart';

/// Pied d'un assistant en étapes : « Retour » à gauche, bouton principal à droite.
///
/// [wide] : bouton de largeur fixe à droite (tablette, ordinateur).
class WizardFooter extends StatelessWidget {
  const WizardFooter({
    super.key,
    required this.label,
    required this.onNext,
    this.onBack,
    this.wide = false,
    this.isLoading = false,
    this.horizontalPadding = AppDimens.space24,
  });

  final String label;
  final VoidCallback onNext;
  final VoidCallback? onBack;
  final bool wide;
  final bool isLoading;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    final button = AppButton(
      label: label,
      onPressed: onNext,
      isLoading: isLoading,
    );
    return FormFooter(
      expand: false,
      padding: wide
          ? EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: AppDimens.space16,
            )
          : const EdgeInsets.fromLTRB(
              AppDimens.space16,
              AppDimens.space12,
              AppDimens.space16,
              AppDimens.space16,
            ),
      children: [
        if (onBack != null)
          AppLinkButton(label: 'Retour', onPressed: isLoading ? null : onBack),
        if (wide) ...[
          const Spacer(),
          SizedBox(width: AppDimens.buttonWidthWizard, child: button),
        ] else
          Expanded(child: button),
      ],
    );
  }
}
