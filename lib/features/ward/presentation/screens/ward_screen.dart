import 'package:lopitalo/core/clinical/counted.dart';
import 'package:lopitalo/core/widgets/access/access_gate.dart';
import 'package:lopitalo/core/access/app_access.dart';
import 'package:flutter/material.dart';
import 'package:lopitalo/core/widgets/feedback/empty_state.dart';
import 'package:lopitalo/features/ward/presentation/bloc/ward_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/buttons/app_icon_button.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_layout.dart';
import 'package:lopitalo/core/widgets/layout/pane.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/navigation/main_top_bar.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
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
  @override
  Widget build(BuildContext context) {
    final layout = AppLayout.of(context);
    return WardBuilder(
      builder: (context, data) {
        final selected = data.selected?.bed ?? '';
        void onBed(WardBed bed) {
          context.read<WardBloc>().add(WardBedSelected(bed));
          if (layout.isPhone || bed.state != BedState.occupied) {
            showBedSheet(context, bed, data.details[bed.bedId]);
          }
        }

        return AppPage(
          navigation: true,
          topBar: MainTopBar(
            title: 'Plan des lits',
            desktopTitle: data.service,
            serviceSelector: false,
            leading: TopBarLeading.back,
            subtitle:
                '${data.service} · ${counted(data.patientCount, 'patient')} · '
                '${counted(data.freeCount, 'libre')}',
            account: false,
            actions: [
              if (layout.isPhone &&
                  context.allows(AppAction.manageOrganization))
                AppIconButton(
                  icon: AppIcons.moreVertical,
                  label: 'Plus',
                  onPressed: () => context.push(AppRoutes.rooms),
                ),
            ],
          ),
          body: data.rooms.isEmpty
              ? Center(
                  child: EmptyState(
                    icon: AppIcons.bed,
                    title: 'Aucune salle dans ce service',
                    detail:
                        'Ajoutez les salles et leurs lits pour placer '
                        'les patients.',
                    action: context.allows(AppAction.manageOrganization)
                        ? AppButton(
                            label: 'Salles et lits',
                            onPressed: () => context.push(AppRoutes.rooms),
                          )
                        : null,
                  ),
                )
              : switch (layout) {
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
                      WardRooms(columns: 2, onBed: onBed),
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
                              columns: 2,
                              onBed: onBed,
                              selectedBed: selected,
                            ),
                          ],
                        ),
                      ),
                      Pane(
                        divider: PaneDivider.left,
                        child: _Detail(detail: data.selected),
                      ),
                    ],
                  ),
                  AppLayout.desktop => _DesktopWard(
                    data: data,
                    selected: selected,
                    onBed: onBed,
                  ),
                },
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
                    AccessGate(
                      action: AppAction.admitPatient,
                      child: AppButton(
                        label: 'Admettre un patient',
                        icon: AppIcons.add,
                        onPressed: () => context.push(AppRoutes.admission),
                      ),
                    ),
                  ],
                ),
              ),
              WardRooms(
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
          child: _Detail(detail: data.selected),
        ),
      ],
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.detail});

  final BedDetail? detail;

  @override
  Widget build(BuildContext context) => detail == null
      ? const Center(
          child: EmptyState(icon: AppIcons.bed, title: 'Aucun patient'),
        )
      : BedDetailPanel(detail: detail!);
}
