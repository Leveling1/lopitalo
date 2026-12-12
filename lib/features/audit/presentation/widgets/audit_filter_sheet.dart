import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/forms/app_chip.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/overlays/app_sheet.dart';
import 'package:lopitalo/core/widgets/overlays/sheet_actions.dart';
import 'package:lopitalo/features/audit/domain/entities/audit_data.dart';

/// Filtres du journal ; le bouton annonce combien d'actions correspondent.
class AuditFilterSheet extends StatefulWidget {
  const AuditFilterSheet({super.key, required this.data});

  final AuditData data;

  static Future<void> show(BuildContext context, AuditData data) =>
      showAppSheet<void>(
        context: context,
        builder: (_) => AuditFilterSheet(data: data),
      );

  @override
  State<AuditFilterSheet> createState() => _AuditFilterSheetState();
}

class _AuditFilterSheetState extends State<AuditFilterSheet> {
  int _period = 0;
  int _type = 0;

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final close = Navigator.of(context).pop;
    return AppSheet(
      children: [
        Text('Filtrer', style: context.text.titleLarge),
        AppField(
          label: 'Période',
          child: ChipWrap(
            children: [
              for (final (i, l) in d.periods.indexed)
                AppChip(
                  label: l,
                  selected: i == _period,
                  onTap: () => setState(() => _period = i),
                ),
              const AppChip(label: 'Dates', icon: AppIcons.calendar),
            ],
          ),
        ),
        AppField(
          label: 'Type',
          child: ChipWrap(
            children: [
              for (final (i, l) in d.types.indexed)
                AppChip(
                  label: l,
                  selected: i == _type,
                  onTap: () => setState(() => _type = i),
                ),
            ],
          ),
        ),
        AppField(
          label: 'Personne',
          child: AppInput(
            placeholder: 'Toutes',
            leadingIcon: AppIcons.user,
            trailingIcon: AppIcons.chevronDown,
            onTap: () {},
          ),
        ),
        SheetActions(
          children: [
            AppButton(
              label: 'Effacer',
              style: AppButtonStyle.secondary,
              onPressed: () => setState(() => _period = _type = 0),
            ),
            AppButton(label: 'Voir ${d.resultCount} actions', onPressed: close),
          ],
        ),
      ],
    );
  }
}
