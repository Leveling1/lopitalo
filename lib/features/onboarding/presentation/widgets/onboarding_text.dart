import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/widgets/data/page_dots.dart';
import 'package:lopitalo/features/onboarding/domain/entities/onboarding_content.dart';

/// Points de page, titre et texte d'une page de l'onboarding, centrés.
class OnboardingText extends StatelessWidget {
  const OnboardingText({
    super.key,
    required this.page,
    required this.index,
    required this.count,
    required this.titleStyle,
    required this.bodyStyle,
    required this.titleGap,
    required this.bodyGap,
    required this.maxWidth,
  });

  final OnboardingPage page;
  final int index;
  final int count;
  final TextStyle titleStyle;
  final TextStyle bodyStyle;
  final double titleGap;
  final double bodyGap;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        PageDots(count: count, index: index),
        SizedBox(height: titleGap),
        Text(page.title, style: titleStyle, textAlign: TextAlign.center),
        SizedBox(height: bodyGap),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Text(
            page.description,
            style: bodyStyle,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}
