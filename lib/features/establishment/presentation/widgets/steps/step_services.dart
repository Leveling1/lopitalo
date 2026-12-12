import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/buttons/app_icon_button.dart';
import 'package:lopitalo/core/widgets/forms/app_chip.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';

/// Étape 2 : la liste libre des services.
class StepServices extends StatelessWidget {
  const StepServices({super.key, required this.data});

  final RegistrationDraft data;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimens.space16,
            AppDimens.space14,
            AppDimens.space16,
            AppDimens.space0,
          ),
          child: Column(
            children: [
              for (var i = 0; i < data.services.length; i++) ...[
                if (i > 0) const SizedBox(height: AppDimens.listGap),
                _ServiceRow(name: data.services[i]),
              ],
            ],
          ),
        ),
        FormStack(
          children: [
            AppField(
              label: 'Ajouter un service',
              child: Row(
                children: [
                  Expanded(child: AppInput(initialValue: data.newService)),
                  const SizedBox(width: AppDimens.space8),
                  AppButton(
                    label: 'Ajouter',
                    style: AppButtonStyle.secondary,
                    compact: true,
                    onPressed: () {},
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Suggestions', style: t.caption),
                const SizedBox(height: AppDimens.space8),
                ChipWrap(
                  children: [
                    for (final s in data.suggestions)
                      AppChip(label: s, icon: AppIcons.add, onTap: () {}),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _ServiceRow extends StatelessWidget {
  const _ServiceRow({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppDimens.space16,
        AppDimens.space12,
        AppDimens.serviceRowPaddingRight,
        AppDimens.space12,
      ),
      decoration: AppShapes.box(color: p.surface, borderColor: p.line),
      child: Row(
        children: [
          Expanded(child: Text(name, style: context.text.item)),
          AppIconButton(
            icon: AppIcons.edit,
            label: 'Modifier',
            onPressed: () {},
          ),
        ],
      ),
    );
  }
}
