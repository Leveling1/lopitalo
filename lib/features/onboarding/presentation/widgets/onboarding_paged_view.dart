import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/animations/app_motion.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/brand/app_wordmark.dart';
import 'package:lopitalo/core/widgets/data/page_dots.dart';
import 'package:lopitalo/features/onboarding/domain/entities/onboarding_content.dart';
import 'package:lopitalo/features/onboarding/presentation/widgets/onboarding_actions.dart';
import 'package:lopitalo/features/onboarding/presentation/widgets/onboarding_illustration.dart';
import 'package:lopitalo/features/onboarding/presentation/widgets/onboarding_text.dart';

/// Onboarding du téléphone et de la tablette : illustration, points et texte
/// centrés ; on change de page par un fondu (bouton ou geste horizontal),
/// les points restent en place. Boutons fixés en bas.
class OnboardingPagedView extends StatelessWidget {
  const OnboardingPagedView({
    super.key,
    required this.pages,
    required this.index,
    required this.onNext,
    required this.onPrevious,
    required this.onSkip,
    required this.onSignIn,
    this.tablet = false,
  });

  final List<OnboardingPage> pages;
  final int index;
  final VoidCallback onNext;
  final VoidCallback onPrevious;
  final VoidCallback onSkip;
  final VoidCallback onSignIn;
  final bool tablet;

  void _onSwipe(DragEndDetails details) {
    final v = details.primaryVelocity ?? 0;
    if (v < -AppMotion.swipeVelocity) onNext();
    if (v > AppMotion.swipeVelocity) onPrevious();
  }

  @override
  Widget build(BuildContext context) {
    final actions = OnboardingActions(
      isLast: index == pages.length - 1,
      onNext: onNext,
      onSkip: onSkip,
      onSignIn: onSignIn,
      gap: tablet ? AppDimens.space12 : AppDimens.space10,
    );
    return Padding(
      padding: tablet
          ? const EdgeInsets.fromLTRB(
              AppDimens.onboardingPaddingHTablet,
              AppDimens.space0,
              AppDimens.onboardingPaddingHTablet,
              AppDimens.space40,
            )
          : const EdgeInsets.fromLTRB(
              AppDimens.space20,
              AppDimens.space0,
              AppDimens.space20,
              AppDimens.space8,
            ),
      child: Column(
        children: [
          SizedBox(
            height: tablet
                ? AppDimens.onboardingTopHeightTablet
                : AppDimens.onboardingTopHeight,
            child: Center(
              child: AppWordmark(
                size: tablet
                    ? AppDimens.wordmarkTablet
                    : AppDimens.wordmarkPhone,
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragEnd: _onSwipe,
              child: LayoutBuilder(
                builder: (context, box) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: Center(
                      child: _PageContent(
                        pages: pages,
                        index: index,
                        tablet: tablet,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppDimens.space16),
          tablet
              ? SizedBox(
                  width: AppDimens.onboardingActionsWidthTablet,
                  child: actions,
                )
              : actions,
        ],
      ),
    );
  }
}

/// Bloc centré : illustration (fondu), points fixes, texte (fondu).
class _PageContent extends StatelessWidget {
  const _PageContent({
    required this.pages,
    required this.index,
    required this.tablet,
  });

  final List<OnboardingPage> pages;
  final int index;
  final bool tablet;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedSwitcher(
          duration: AppMotion.page,
          switchInCurve: AppMotion.standardCurve,
          switchOutCurve: AppMotion.exit,
          child: OnboardingIllustrationView(
            key: ValueKey(pages[index].illustration),
            illustration: pages[index].illustration,
            scale: tablet ? AppDimens.illScaleTablet : 1,
          ),
        ),
        SizedBox(height: tablet ? AppDimens.space48 : AppDimens.space18),
        PageDots(count: pages.length, index: index),
        SizedBox(height: tablet ? AppDimens.space32 : AppDimens.space18),
        // Tous les textes sont empilés : la hauteur du bloc ne change pas
        // d'une page à l'autre, donc rien ne saute pendant le fondu.
        Stack(
          alignment: Alignment.topCenter,
          children: [
            for (var i = 0; i < pages.length; i++)
              IgnorePointer(
                ignoring: i != index,
                child: ExcludeSemantics(
                  excluding: i != index,
                  child: AnimatedOpacity(
                    opacity: i == index ? 1 : 0,
                    duration: AppMotion.page,
                    curve: AppMotion.standardCurve,
                    child: OnboardingText(
                      page: pages[i],
                      index: i,
                      count: pages.length,
                      showDots: false,
                      titleStyle: tablet
                          ? t.onboardingTitleLarge
                          : t.onboardingTitle,
                      bodyStyle: tablet ? t.bodyLargeOnboarding : t.body,
                      titleGap: AppDimens.space0,
                      bodyGap: tablet ? AppDimens.space16 : AppDimens.space10,
                      maxWidth: tablet
                          ? AppDimens.onboardingTextMaxWidthTablet
                          : AppDimens.onboardingTextMaxWidth,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
