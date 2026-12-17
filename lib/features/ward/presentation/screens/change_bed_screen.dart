import 'package:lopitalo/features/ward/domain/entities/ward_plan.dart';
import 'package:flutter/material.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/features/ward/presentation/bloc/ward_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/forms/app_chip.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/card_grid.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/layout/form_footer.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/ward/presentation/widgets/bed_card.dart';
import 'package:lopitalo/features/ward/presentation/widgets/ward_builder.dart';
import 'package:lopitalo/core/routes/page_location.dart';

/// Changer de lit : seuls les lits libres sont proposés ; le bouton reprend
/// le lit choisi.
class ChangeBedScreen extends StatefulWidget {
  const ChangeBedScreen({super.key});

  @override
  State<ChangeBedScreen> createState() => _ChangeBedScreenState();
}

class _ChangeBedScreenState extends State<ChangeBedScreen> {
  @override
  void initState() {
    super.initState();
    context.read<WardBloc>()
      ..add(const WardTransferSelectionChanged())
      ..add(const WardRequested());
  }

  @override
  Widget build(BuildContext context) {
    final forAdmission = context.pageUri.queryParameters['mode'] == 'admission';
    return BlocListener<WardBloc, WardState>(
      listenWhen: (a, b) => a.actionStatus != b.actionStatus,
      listener: (context, state) {
        if (state.actionStatus == LoadStatus.success) {
          context.pop();
        } else if (state.actionStatus == LoadStatus.failure) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(content: Text(state.actionFailure?.message ?? '')),
            );
        }
      },
      child: WardBuilder(
        builder: (context, data) => BlocBuilder<WardBloc, WardState>(
          buildWhen: (a, b) =>
              a.transferBedId != b.transferBedId ||
              a.transferReason != b.transferReason ||
              a.actionStatus != b.actionStatus ||
              a.data != b.data,
          builder: (context, selection) {
            final selectedBed = selection.selectedTransferBed;
            final bed = selectedBed?.bed ?? '';
            final reason = selection.transferReason;
            final nobody = !forAdmission && data.transferPatient.isEmpty;
            return AppPage(
              topBar: AppTopBar(
                title: 'Changer de lit',
                subtitle: forAdmission
                    ? data.service
                    : nobody
                    ? 'Aucun patient choisi'
                    : '${data.transferPatient} · actuellement ${data.transferFrom}',
                leading: TopBarLeading.back,
              ),
              footer: FormFooter(
                children: [
                  AppButton(
                    isLoading: selection.actionStatus == LoadStatus.loading,
                    label: bed.isEmpty
                        ? 'Aucun lit libre'
                        : forAdmission
                        ? 'Choisir le lit $bed'
                        : 'Transférer en $bed',
                    onPressed: bed.isEmpty || nobody
                        ? null
                        : () => context.read<WardBloc>().add(
                            WardBedChanged(
                              bed,
                              reason,
                              bedId: selectedBed?.bedId,
                              forAdmission: forAdmission,
                            ),
                          ),
                  ),
                ],
              ),
              body: CenteredContent(
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: SectionHeader(
                        title: 'Lits libres',
                        meta: data.service,
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimens.space16,
                      ),
                      sliver: SliverList.builder(
                        itemCount: (data.transferBeds.length / 2).ceil(),
                        itemBuilder: (context, index) => Padding(
                          padding: const EdgeInsets.only(
                            bottom: AppDimens.space8,
                          ),
                          child: CardGrid(
                            columns: 2,
                            children: [
                              for (
                                var i = index * 2;
                                i < (index + 1) * 2 &&
                                    i < data.transferBeds.length;
                                i++
                              )
                                _TransferBedCard(
                                  bed: data.transferBeds[i],
                                  selectedBedId: selectedBed?.bedId,
                                  reason: reason,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (!forAdmission)
                      SliverToBoxAdapter(
                        child: Column(
                          children: [
                            const SectionHeader(title: 'Motif'),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppDimens.space16,
                                AppDimens.space0,
                                AppDimens.space16,
                                AppDimens.space16,
                              ),
                              child: ChipWrap(
                                children: [
                                  for (
                                    var i = 0;
                                    i < data.transferReasons.length;
                                    i++
                                  )
                                    AppChip(
                                      label: data.transferReasons[i],
                                      selected: i == reason,
                                      onTap: () => context.read<WardBloc>().add(
                                        WardTransferSelectionChanged(
                                          bedId: selectedBed?.bedId,
                                          reasonIndex: i,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _TransferBedCard extends StatelessWidget {
  const _TransferBedCard({
    required this.bed,
    required this.selectedBedId,
    required this.reason,
  });
  final WardBed bed;
  final String? selectedBedId;
  final int reason;
  @override
  Widget build(BuildContext context) => BedCard(
    bed: bed,
    compact: true,
    subtitle: bed.room,
    selected: bed.bedId == selectedBedId,
    onTap: () => context.read<WardBloc>().add(
      WardTransferSelectionChanged(bedId: bed.bedId, reasonIndex: reason),
    ),
  );
}
