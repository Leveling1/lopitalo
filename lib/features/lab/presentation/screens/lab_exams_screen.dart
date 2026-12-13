import 'package:lopitalo/core/widgets/access/access_gate.dart';
import 'package:lopitalo/core/access/app_access.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/features/lab/presentation/bloc/lab_bloc.dart';
import 'package:lopitalo/core/widgets/feedback/empty_state.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/buttons/app_fab.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/lab/presentation/widgets/lab_builder.dart';
import 'package:lopitalo/features/lab/presentation/widgets/lab_request_parts.dart';

/// Examens d'un patient, côté service : où en est chaque demande.
class LabExamsScreen extends StatelessWidget {
  const LabExamsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return LabBuilder(
      builder: (context, data) => AppPage(
        topBar: AppTopBar(
          title: 'Examens',
          subtitle: data.patient,
          leading: TopBarLeading.back,
        ),
        fab: data.hasPatient && context.allows(AppAction.requestExam)
            ? AppFab(
                icon: AppIcons.add,
                label: 'Demander',
                onPressed: () => context.push(AppRoutes.labRequest),
              )
            : null,
        body: CenteredContent(
          child: CustomScrollView(
            slivers: [
              if (!data.hasPatient)
                const SliverToBoxAdapter(
                  child: EmptyState(
                    icon: AppIcons.user,
                    title: "Ouvrez d'abord la fiche d'un patient",
                  ),
                ),
              if (data.result case final result?)
                SliverToBoxAdapter(
                  child: Column(
                    children: [
                      const SectionHeader(title: 'Résultat disponible'),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppDimens.space16,
                        ),
                        child: NewResultCard(
                          exam: result.exam,
                          flags: result.flags,
                          onTap: () => context.push(AppRoutes.labResult),
                        ),
                      ),
                    ],
                  ),
                ),
              SliverToBoxAdapter(
                child: SectionHeader(
                  title: 'En cours',
                  meta: '${data.tracks.length}',
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.only(bottom: AppDimens.fabClearance),
                sliver: SliverList.separated(
                  itemCount: data.tracks.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: AppDimens.borderThin),
                  itemBuilder: (context, index) {
                    final track = data.tracks[index];
                    return ExamTrackRow(
                      track: track,
                      onTap: data.canRespond
                          ? () {
                              context.read<LabBloc>().add(
                                LabRequestSelected(track.requestId),
                              );
                              context.push(AppRoutes.labEntry);
                            }
                          : null,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
