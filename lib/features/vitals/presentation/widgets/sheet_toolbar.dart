import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/forms/segmented_control.dart';
import 'package:lopitalo/features/vitals/domain/entities/vitals_data.dart';
import 'package:lopitalo/features/vitals/presentation/widgets/vitals_table.dart';

/// Barre de la feuille de surveillance : période, légende, action.
class SheetToolbar extends StatelessWidget {
  const SheetToolbar({super.key, required this.periods, this.action});

  final List<String> periods;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimens.space16,
        vertical: AppDimens.space12,
      ),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: p.line, width: AppDimens.borderThin),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: AppDimens.periodSelectorWidth,
            child: SegmentedControl(
              labels: periods,
              selected: 1,
              onChanged: (_) {},
            ),
          ),
          const Spacer(),
          Text(
            'Zone grise : normale · rouge : hors norme',
            style: context.text.caption,
          ),
          if (action != null) ...[
            const SizedBox(width: AppDimens.space12),
            action!,
          ],
        ],
      ),
    );
  }
}

/// Tableau de toutes les valeurs, à droite des courbes (ordinateur).
class ValuesPane extends StatelessWidget {
  const ValuesPane({super.key, required this.data});

  final VitalsData data;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.symmetric(
      horizontal: AppDimens.space12,
      vertical: AppDimens.space8,
    ),
    children: [
      const SectionHeader(
        title: 'Valeurs',
        meta: 'du plus récent au plus ancien',
        padding: EdgeInsets.fromLTRB(
          AppDimens.space8,
          AppDimens.space18,
          AppDimens.space16,
          AppDimens.space10,
        ),
      ),
      VitalsTable(data: data),
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppDimens.space8,
          AppDimens.space12,
          AppDimens.space8,
          AppDimens.space0,
        ),
        child: Text(
          'Un tableau aide à repérer un léger écart ; la courbe montre la '
          'tendance. Les deux sont affichés côte à côte.',
          style: context.text.caption,
        ),
      ),
    ],
  );
}
