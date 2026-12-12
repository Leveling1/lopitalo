import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/forms/toggles.dart';
import 'package:lopitalo/features/auth/domain/entities/access_context.dart';

/// Règles du mot de passe : une liste qui se coche.
class PasswordRules extends StatelessWidget {
  const PasswordRules({super.key, required this.rules});

  final List<PasswordRule> rules;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < rules.length; i++) ...[
          if (i > 0) const SizedBox(height: AppDimens.space10),
          Row(
            children: [
              AppCheckbox(value: rules[i].met),
              const SizedBox(width: AppDimens.space10),
              Text(
                rules[i].label,
                style: context.text.bodySmall.copyWith(
                  color: context.palette.ink,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
