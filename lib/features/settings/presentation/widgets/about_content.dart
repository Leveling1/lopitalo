import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/animations/scroll/reveal_on_scroll.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/data/icon_box.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/illustrations/ill_security.dart';
import 'package:lopitalo/core/widgets/layout/card_grid.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';
import 'package:lopitalo/features/settings/domain/entities/security_advice.dart';
import 'security_demo.dart';

/// « À propos » : la sécurité expliquée au personnel, carte par carte.
///
/// Sert à l'écran « À propos » et au panneau de droite des paramètres
/// (tablette, ordinateur). [columns] : cartes côte à côte.
class AboutContent extends StatelessWidget {
  const AboutContent({super.key, this.columns = 1});

  final int columns;

  @override
  Widget build(BuildContext context) {
    const advice = SecurityAdvice.all;
    final rows = (advice.length / columns).ceil();
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppDimens.space16,
        AppDimens.space16,
        AppDimens.space16,
        AppDimens.space32,
      ),
      itemCount: rows + 1,
      itemBuilder: (context, index) {
        if (index == 0) return const _Header();
        final row = advice.skip((index - 1) * columns).take(columns);
        return Padding(
          padding: const EdgeInsets.only(top: AppDimens.listGap),
          child: RevealOnScroll(
            child: CardGrid(
              columns: columns,
              gap: AppDimens.listGap,
              children: [for (final a in row) SecurityAdviceCard(a)],
            ),
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return Column(
      children: [
        const ExcludeSemantics(
          child: RepaintBoundary(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SecurityIllustration(),
            ),
          ),
        ),
        const SizedBox(height: AppDimens.space16),
        Semantics(
          header: true,
          child: Text(
            'La sécurité, expliquée simplement',
            style: t.headlineSmall,
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: AppDimens.space8),
        Text(SecurityAdvice.intro, style: t.body, textAlign: TextAlign.center),
        const SizedBox(height: AppDimens.space8),
      ],
    );
  }
}

/// Une protection : ce que fait l'application, puis le bon geste.
class SecurityAdviceCard extends StatelessWidget {
  const SecurityAdviceCard(this.advice, {super.key});

  final SecurityAdvice advice;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final p = context.palette;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconBox(adviceIcon(advice.topic), tone: IconBoxTone.surface),
              const SizedBox(width: AppDimens.space12),
              Expanded(child: Text(advice.title, style: t.item)),
            ],
          ),
          if (advice.demo != SecurityDemo.none) ...[
            const SizedBox(height: AppDimens.space12),
            SecurityDemoView(advice.demo),
          ],
          const SizedBox(height: AppDimens.space12),
          Text(advice.text, style: t.body),
          const SizedBox(height: AppDimens.space12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppIcon(
                AppIcons.checkCircle,
                size: AppDimens.iconMd,
                color: p.statusActive,
              ),
              const SizedBox(width: AppDimens.space8),
              Expanded(child: Text(advice.gesture, style: t.subtitleStrong)),
            ],
          ),
        ],
      ),
    );
  }
}

AppIcons adviceIcon(SecurityAdviceTopic topic) => switch (topic) {
  SecurityAdviceTopic.account => AppIcons.user,
  SecurityAdviceTopic.password => AppIcons.key,
  SecurityAdviceTopic.session => AppIcons.fingerprint,
  SecurityAdviceTopic.roles => AppIcons.users,
  SecurityAdviceTopic.history => AppIcons.history,
  SecurityAdviceTopic.screen => AppIcons.eyeOff,
  SecurityAdviceTopic.offline => AppIcons.wifiOff,
  SecurityAdviceTopic.lost => AppIcons.phone,
};
