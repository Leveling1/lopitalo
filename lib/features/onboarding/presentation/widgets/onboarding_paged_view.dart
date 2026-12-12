import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/brand/app_wordmark.dart';
import 'package:lopitalo/features/onboarding/domain/entities/onboarding_content.dart';
import 'package:lopitalo/features/onboarding/presentation/widgets/onboarding_actions.dart';
import 'package:lopitalo/features/onboarding/presentation/widgets/onboarding_illustration.dart';
import 'package:lopitalo/features/onboarding/presentation/widgets/onboarding_text.dart';

/// Onboarding du téléphone et de la tablette : pages à faire défiler,
/// boutons fixés en bas.
class OnboardingPagedView extends StatelessWidget {
  const OnboardingPagedView({
    super.key,
    required this.pages,
    required this.index,
    required this.controller,
    required this.onPageChanged,
    required this.onNext,
    required this.onSkip,
    required this.onSignIn,
    this.tablet = false,
  });

  final List<OnboardingPage> pages;
  final int index;
  final PageController controller;
  final ValueChanged<int> onPageChanged;
  final VoidCallback onNext;
  final VoidCallback onSkip;
  final VoidCallback onSignIn;
  final bool tablet;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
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
            child: PageView.builder(
              controller: controller,
              itemCount: pages.length,
              onPageChanged: onPageChanged,
              itemBuilder: (context, i) => SingleChildScrollView(
                child: Column(
                  children: [
                    if (tablet) const SizedBox(height: AppDimens.space40),
                    OnboardingIllustrationView(
                      illustration: pages[i].illustration,
                      scale: tablet ? AppDimens.illScaleTablet : 1,
                    ),
                    SizedBox(
                      height: tablet ? AppDimens.space48 : AppDimens.space18,
                    ),
                    OnboardingText(
                      page: pages[i],
                      index: i,
                      count: pages.length,
                      titleStyle: tablet
                          ? t.onboardingTitleLarge
                          : t.onboardingTitle,
                      bodyStyle: tablet ? t.bodyLargeOnboarding : t.body,
                      titleGap: tablet ? AppDimens.space32 : AppDimens.space18,
                      bodyGap: tablet ? AppDimens.space16 : AppDimens.space10,
                      maxWidth: tablet
                          ? AppDimens.onboardingTextMaxWidthTablet
                          : AppDimens.onboardingTextMaxWidth,
                    ),
                  ],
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
