import 'package:flutter/widgets.dart';

import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import 'app_card.dart';

/// Carte d'un graphique : titre, question à laquelle il répond, légende,
/// graphique, phrase de résumé.
class ChartCard extends StatelessWidget {
  const ChartCard({
    super.key,
    required this.title,
    required this.question,
    required this.child,
    this.legend,
    this.footnote,
  });

  final String title;
  final String question;
  final Widget child;
  final Widget? legend;
  final String? footnote;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return AppCard(
      style: AppCardStyle.outlined,
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimens.space24,
        vertical: AppDimens.space20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: t.item),
                    const SizedBox(height: AppDimens.space4),
                    Text(question, style: t.subtitle),
                  ],
                ),
              ),
              if (legend != null) ...[
                const SizedBox(width: AppDimens.space16),
                legend!,
              ],
            ],
          ),
          const SizedBox(height: AppDimens.space16),
          child,
          if (footnote != null) ...[
            const SizedBox(height: AppDimens.space6),
            Text(footnote!, style: t.caption),
          ],
        ],
      ),
    );
  }
}
