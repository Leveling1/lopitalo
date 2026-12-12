import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/widgets/illustrations/ill_alerts.dart';
import 'package:lopitalo/core/widgets/illustrations/ill_beds.dart';
import 'package:lopitalo/core/widgets/illustrations/ill_establishment.dart';
import 'package:lopitalo/core/widgets/illustrations/ill_offline.dart';
import 'package:lopitalo/features/onboarding/domain/entities/onboarding_content.dart';

/// Illustration animée d'une page de l'onboarding, à l'échelle [scale].
class OnboardingIllustrationView extends StatelessWidget {
  const OnboardingIllustrationView({
    super.key,
    required this.illustration,
    this.scale = 1,
    this.halo = true,
  });

  final OnboardingIllustration illustration;
  final double scale;
  final bool halo;

  @override
  Widget build(BuildContext context) => switch (illustration) {
    OnboardingIllustration.beds => BedsIllustration(scale: scale, halo: halo),
    OnboardingIllustration.alerts => AlertsIllustration(
      scale: scale,
      halo: halo,
    ),
    OnboardingIllustration.offline => OfflineIllustration(
      scale: scale,
      halo: halo,
    ),
    OnboardingIllustration.establishment => EstablishmentIllustration(
      scale: scale,
      halo: halo,
    ),
  };
}
