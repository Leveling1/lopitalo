import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/animations/app_motion.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/brand/app_wordmark.dart';
import 'package:lopitalo/features/onboarding/domain/entities/onboarding_content.dart';
import 'package:lopitalo/features/onboarding/presentation/widgets/onboarding_actions.dart';
import 'package:lopitalo/features/onboarding/presentation/widgets/onboarding_illustration.dart';
import 'package:lopitalo/features/onboarding/presentation/widgets/onboarding_text.dart';

/// Onboarding de l'ordinateur : illustration à gauche sur fond bleu très
/// clair, texte et boutons à droite. Les flèches du clavier changent de page.
class OnboardingDesktopView extends StatelessWidget {
  const OnboardingDesktopView({
    super.key,
    required this.pages,
    required this.index,
    required this.onNext,
    required this.onSkip,
    required this.onSignIn,
  });

  final List<OnboardingPage> pages;
  final int index;
  final VoidCallback onNext;
  final VoidCallback onSkip;
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    final page = pages[index];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: AppDimens.onboardingDesktopLeftFlex.toInt(),
          child: Container(
            margin: const EdgeInsets.all(AppDimens.space24),
            decoration: AppShapes.box(
              color: p.surfaceTint,
              radius: AppDimens.radiusXl,
            ),
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: AnimatedSwitcher(
                duration: AppMotion.page,
                child: OnboardingIllustrationView(
                  key: ValueKey(page.illustration),
                  illustration: page.illustration,
                  scale: AppDimens.illScaleDesktop,
                  halo: false,
                ),
              ),
            ),
          ),
        ),
        Expanded(
          flex: AppDimens.onboardingDesktopRightFlex.toInt(),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimens.space48,
              AppDimens.space48,
              AppDimens.space72,
              AppDimens.space48,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppWordmark(size: AppDimens.wordmarkDesktop),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          OnboardingText(
                            page: page,
                            index: index,
                            count: pages.length,
                            titleStyle: t.onboardingTitleLarge,
                            bodyStyle: t.bodyOnboardingDesktop,
                            titleGap: AppDimens.space28,
                            bodyGap: AppDimens.space16,
                            maxWidth: AppDimens.onboardingTextMaxWidthDesktop,
                          ),
                          const SizedBox(height: AppDimens.space40),
                          SizedBox(
                            width: AppDimens.onboardingActionsWidthDesktop,
                            child: OnboardingActions(
                              isLast: index == pages.length - 1,
                              onNext: onNext,
                              onSkip: onSkip,
                              onSignIn: onSignIn,
                              gap: AppDimens.space12,
                            ),
                          ),
                          const SizedBox(height: AppDimens.space20),
                          const _KeyboardHint(),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _KeyboardHint extends StatelessWidget {
  const _KeyboardHint();

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const _Key('←'),
        const SizedBox(width: AppDimens.space4),
        const _Key('→'),
        const SizedBox(width: AppDimens.space4),
        Text('pour changer de page', style: t.caption),
      ],
    );
  }
}

class _Key extends StatelessWidget {
  const _Key(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimens.space7,
        vertical: AppDimens.space2,
      ),
      decoration: AppShapes.box(
        color: p.surface,
        radius: AppDimens.radiusXs,
        borderColor: p.line,
      ),
      child: Text(label, style: context.text.keyHint),
    );
  }
}
