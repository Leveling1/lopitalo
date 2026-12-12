import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/buttons/app_icon_button.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_layout.dart';
import 'package:lopitalo/core/widgets/layout/pane.dart';
import 'package:lopitalo/core/widgets/navigation/main_top_bar.dart';
import 'package:lopitalo/features/ward/domain/entities/ward_plan.dart';
import 'package:lopitalo/features/ward/presentation/widgets/bed_detail_panel.dart';
import 'package:lopitalo/features/ward/presentation/widgets/bed_sheets.dart';
import 'package:lopitalo/features/ward/presentation/widgets/ward_builder.dart';
import 'package:lopitalo/features/ward/presentation/widgets/ward_rooms.dart';

/// Plan des lits : l'écran central du soignant.
class WardScreen extends StatefulWidget {
  const WardScreen({super.key});

  @override
  State<WardScreen> createState() => _WardScreenState();
}

class _WardScreenState extends State<WardScreen> {
  /// Lit sélectionné sur grand écran (état visuel).
  String? _selected;

  @override
  Widget build(BuildContext context) {
    final layout = AppLayout.of(context);
    return WardBuilder(
      builder: (context, data) {
        final selected = _selected ?? data.selected.bed;
        void onBed(WardBed bed) {
          if (layout.isPhone || bed.state != BedState.occupied) {
            showBedSheet(context, bed, data.selected);
          } else {
            setState(() => _selected = bed.bed);
          }
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MainTopBar(
              title: 'Plan des lits',
              subtitle:
                  '${data.service} · ${data.patientCount} patients · '
                  '${data.freeCount} libres',
              account: false,
              actions: [
                if (layout.isPhone)
                  AppIconButton(
                    icon: AppIcons.moreVertical,
                    label: 'Plus',
                    onPressed: () => context.push(AppRoutes.rooms),
                  ),
              ],
            ),
            Expanded(
              child: switch (layout) {
                AppLayout.phone => ListView(
                  padding: const EdgeInsets.only(bottom: AppDimens.space16),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppDimens.space16,
                        AppDimens.space16,
                        AppDimens.space16,
                        AppDimens.space0,
                      ),
                      child: WardFilters(filters: data.filters),
                    ),
                    WardRooms(rooms: data.rooms, columns: 2, onBed: onBed),
                  ],
                ),
                AppLayout.tablet => SplitPanes(
                  children: [
                    Pane(
                      width: AppDimens.wardPaneWidth,
                      child: ListView(
                        padding: const EdgeInsets.only(
                          bottom: AppDimens.space16,
                        ),
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              AppDimens.space16,
                              AppDimens.space16,
                              AppDimens.space16,
                              AppDimens.space0,
                            ),
                            child: WardFilters(filters: data.filters),
                          ),
                          WardRooms(
                            rooms: data.rooms,
                            columns: 2,
                            onBed: onBed,
                            selectedBed: selected,
                          ),
                        ],
                      ),
                    ),
                    Pane(
                      divider: PaneDivider.left,
                      child: BedDetailPanel(detail: data.selected),
                    ),
                  ],
                ),
                AppLayout.desktop => _DesktopWard(
                  data: data,
                  selected: selected,
                  onBed: onBed,
                ),
              },
            ),
          ],
        );
      },
    );
  }
}

class _DesktopWard extends StatelessWidget {
  const _DesktopWard({
    required this.data,
    required this.selected,
    required this.onBed,
  });

  final WardPlan data;
  final String selected;
  final ValueChanged<WardBed> onBed;

  @override
  Widget build(BuildContext context) {
    return SplitPanes(
      children: [
        Pane(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppDimens.space16,
              AppDimens.space20,
              AppDimens.space16,
              AppDimens.space16,
            ),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimens.space8,
                ),
                child: Row(
                  children: [
                    Expanded(child: WardFilters(filters: data.filters)),
                    AppButton(
                      label: 'Admettre un patient',
                      icon: AppIcons.add,
                      onPressed: () => context.push(AppRoutes.admission),
                    ),
                  ],
                ),
              ),
              WardRooms(
                rooms: data.rooms,
                columns: 6,
                gap: AppDimens.space10,
                horizontalPadding: AppDimens.space8,
                onBed: onBed,
                selectedBed: selected,
              ),
            ],
          ),
        ),
        Pane(
          width: AppDimens.paneDetail,
          divider: PaneDivider.left,
          child: BedDetailPanel(detail: data.selected),
        ),
      ],
    );
  }
}
