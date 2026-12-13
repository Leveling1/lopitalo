import 'package:flutter/widgets.dart';

import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../data/icon_box.dart';
import '../icons/app_icons.dart';

/// Liste vide : une icône, ce qui manque et, si utile, l'action pour commencer.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.detail,
    this.action,
  });

  final AppIcons icon;
  final String title;
  final String? detail;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimens.space24,
        vertical: AppDimens.space48,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconBox(icon),
          const SizedBox(height: AppDimens.space16),
          Text(title, style: t.item, textAlign: TextAlign.center),
          if (detail != null) ...[
            const SizedBox(height: AppDimens.space4),
            Text(detail!, style: t.subtitle, textAlign: TextAlign.center),
          ],
          if (action != null) ...[
            const SizedBox(height: AppDimens.space20),
            action!,
          ],
        ],
      ),
    );
  }
}
