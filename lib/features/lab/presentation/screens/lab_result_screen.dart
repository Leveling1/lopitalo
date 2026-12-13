import 'package:flutter/material.dart';
import 'package:lopitalo/core/widgets/feedback/empty_state.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/charts/sparkline.dart';
import 'package:lopitalo/core/widgets/data/app_table.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/feedback/alarm_banner.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/lab/presentation/widgets/lab_builder.dart';

/// Résultat consulté : valeurs, norme et petite courbe d'évolution.
class LabResultScreen extends StatelessWidget {
  const LabResultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return LabBuilder(
      builder: (context, data) {
        final result = data.result;
        if (result == null) {
          return AppPage(
            topBar: const AppTopBar(
              title: 'Résultat',
              leading: TopBarLeading.back,
            ),
            body: const Center(
              child: EmptyState(
                icon: AppIcons.checkCircle,
                title: 'Aucun résultat pour ce patient',
              ),
            ),
          );
        }
        return AppPage(
          topBar: AppTopBar(
            title: result.exam,
            subtitle: '${data.patient} · ${result.date}',
            leading: TopBarLeading.back,
          ),
          body: CenteredContent(
            child: ListView(
              padding: const EdgeInsets.only(bottom: AppDimens.space16),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimens.space16,
                    AppDimens.space16,
                    AppDimens.space16,
                    AppDimens.space0,
                  ),
                  child: AlarmBanner(
                    tone: AlarmTone.soft,
                    icon: AppIcons.alert,
                    title: result.alarm,
                    subtitle: result.validatedBy,
                  ),
                ),
                if (result.text.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(AppDimens.space16),
                    child: SelectableText(result.text, style: t.body),
                  ),
                if (result.params.isNotEmpty) ...[
                  const SectionHeader(
                    title: 'Résultats',
                    meta: '3 derniers examens',
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimens.space8,
                    ),
                    child: AppTable(
                      columns: const [
                        AppTableColumn('Paramètre', flex: 1),
                        AppTableColumn('Valeur'),
                        AppTableColumn('Évolution'),
                      ],
                      rows: [
                        for (final p in result.params)
                          AppTableRow([
                            AppTableText(
                              p.name,
                              bold: true,
                              secondary: '${p.normal} ${p.unit}',
                            ),
                            Text(
                              p.value,
                              style: p.alert
                                  ? t.monoStrong.copyWith(
                                      color: context.palette.urgent,
                                    )
                                  : t.mono,
                            ),
                            Sparkline(
                              values: p.history,
                              normalLow: p.normalLow,
                              normalHigh: p.normalHigh,
                              min: p.min,
                              max: p.max,
                            ),
                          ]),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppDimens.space16,
                      AppDimens.space8,
                      AppDimens.space16,
                      AppDimens.space0,
                    ),
                    child: Text(result.note, style: t.caption),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
