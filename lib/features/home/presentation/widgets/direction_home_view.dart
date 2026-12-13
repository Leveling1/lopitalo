import 'package:lopitalo/core/widgets/access/access_gate.dart';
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
    // Chaque raccourci n'ouvre que les écrans permis.
    final figureRoutes = [
      '${AppRoutes.patients}?scope=hospital',
      '${AppRoutes.services}?filter=free',
      '${AppRoutes.alerts}?scope=hospital',
    ];
    final canOpenFigures = !figureRoutes
        .map(context.canOpen)
        .toList()
        .contains(false);
    final todayRoutes = [
      '${AppRoutes.patients}?scope=hospital&period=admissions',
      '${AppRoutes.archives}?scope=hospital&period=discharges',
    ];
    final canOpenToday = context.canOpen(AppRoutes.patients);
    return ListView(
      padding: const EdgeInsets.only(
        top: AppDimens.space16,
        bottom: AppDimens.space16,
      ),
      children: [
        ServiceFigures(
          figures: data.directionFigures,
          onFigure: canOpenFigures
              ? (i) => context.push(figureRoutes[i.clamp(0, 2)])
              : null,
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
                  onTap: canOpenToday && i < todayRoutes.length
                      ? () => context.push(todayRoutes[i])
                      : null,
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
  Widget build(BuildContext context) {
    final canOpenWard = context.canOpen(AppRoutes.ward);
    return AppTable(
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
            onTap: canOpenWard
                ? () => context.push(
                    Uri(
                      path: AppRoutes.ward,
                      queryParameters: {'unit': s.unitId},
                    ).toString(),
                  )
                : null,
          ),
      ],
    );
  }
}
