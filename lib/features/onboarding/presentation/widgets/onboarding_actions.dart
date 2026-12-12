import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';

/// « Continuer » et « Passer » ; sur la dernière page, « Commencer » et
/// « J'ai déjà un compte ».
class OnboardingActions extends StatelessWidget {
  const OnboardingActions({
    super.key,
    required this.isLast,
    required this.onNext,
    required this.onSkip,
    required this.onSignIn,
    this.gap = AppDimens.space10,
  });

  final bool isLast;
  final VoidCallback onNext;
  final VoidCallback onSkip;
  final VoidCallback onSignIn;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        AppButton(
          label: isLast ? 'Commencer' : 'Continuer',
          expand: true,
          onPressed: isLast ? onSkip : onNext,
        ),
        SizedBox(height: gap),
        AppButton(
          label: isLast ? "J'ai déjà un compte" : 'Passer',
          style: AppButtonStyle.soft,
          expand: true,
          onPressed: isLast ? onSignIn : onSkip,
        ),
      ],
    );
  }
}
