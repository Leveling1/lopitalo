import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/data/app_table.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';
import 'package:lopitalo/features/home/domain/entities/home_overview.dart';
import 'package:lopitalo/features/home/presentation/widgets/care_home_view.dart';

/// Accueil de la direction sur téléphone : « où reste-t-il de la place ? ».
class DirectionHomeView extends StatelessWidget {
  const DirectionHomeView({super.key, required this.data});

  final HomeOverview data;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return ListView(
      padding: const EdgeInsets.only(
        top: AppDimens.space16,
        bottom: AppDimens.space16,
      ),
      children: [
        ServiceFigures(
          figures: data.directionFigures,
          onFigure: (i) => context.push(switch (i) {
            0 => '${AppRoutes.patients}?scope=hospital',
            1 => '${AppRoutes.services}?filter=free',
            _ => '${AppRoutes.alerts}?scope=hospital',
          }),
        ),
        const SectionHeader(
          title: 'Lits par service',
          meta: 'occupés · libres',
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppDimens.space8),
          child: OccupancyTable(occupancy: data.occupancy),
        ),
        const SectionHeader(title: "Aujourd'hui"),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppDimens.space16),
          child: Column(
            children: [
              for (var i = 0; i < data.todayFigures.length; i++) ...[
                if (i > 0) const SizedBox(height: AppDimens.listGap),
                AppCard(
                  onTap: () => context.push(
                    '${i == 0 ? AppRoutes.patients : AppRoutes.archives}?scope=hospital&period=${i == 0 ? 'admissions' : 'discharges'}',
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(data.todayFigures[i].label, style: t.item),
                      ),
                      Text(data.todayFigures[i].value, style: t.mono),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Lits occupés et libres, service par service.
class OccupancyTable extends StatelessWidget {
  const OccupancyTable({super.key, required this.occupancy});

  final List<ServiceOccupancy> occupancy;

  @override
  Widget build(BuildContext context) => AppTable(
    columns: const [
      AppTableColumn('Service', flex: 2),
      AppTableColumn('Occupés', alignEnd: true),
      AppTableColumn('Libres', alignEnd: true),
    ],
    rows: [
      for (final s in occupancy)
        AppTableRow(
          [
            AppTableText(s.name, bold: true),
            AppTableText('${s.occupied}/${s.total}', mono: true),
            AppTableText('${s.free}', mono: true),
          ],
          onTap: () => context.push(
            Uri(
              path: AppRoutes.ward,
              queryParameters: {'unit': s.unitId},
            ).toString(),
          ),
        ),
    ],
  );
}
