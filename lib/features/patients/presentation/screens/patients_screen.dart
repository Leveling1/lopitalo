import 'package:flutter/material.dart';
import 'package:lopitalo/core/widgets/feedback/empty_state.dart';
import 'package:lopitalo/features/patients/presentation/widgets/patient_filters.dart';
import 'package:lopitalo/features/patients/presentation/widgets/archived_patient_row.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/buttons/app_fab.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_layout.dart';
import 'package:lopitalo/core/widgets/layout/pane.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/navigation/main_top_bar.dart';
import 'package:lopitalo/features/patients/presentation/widgets/patient_list.dart';
import 'package:lopitalo/features/patients/presentation/widgets/patients_builder.dart';

/// Patients hospitalisés et sortis, filtrés par service.
class PatientsScreen extends StatelessWidget {
  const PatientsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final desktop = AppLayout.of(context).isDesktop;
    return PatientsBuilder(
      builder: (context, data) {
        final filters = PatientFilters(data: data);
        final empty = data.showArchives
            ? data.archives.isEmpty
            : data.patients.isEmpty;
        final admit = AppButton(
          label: 'Admettre',
          icon: AppIcons.add,
          onPressed: () => context.push(AppRoutes.admission),
        );
        return AppPage(
          navigation: true,
          fab: !desktop && !empty && data.services.isNotEmpty
              ? AppFab(
                  icon: AppIcons.add,
                  label: 'Admettre',
                  semanticLabel: 'Admettre un patient',
                  onPressed: () => context.push(AppRoutes.admission),
                )
              : null,
          topBar: MainTopBar(
            title: data.listTitle,
            subtitle:
                '${data.service} · ${data.showArchives ? data.archiveCount : data.patients.length} affichés',
            desktopTitle: data.listTitle,
            search: !data.showArchives,
            serviceSelector: false,
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppDimens.space16),
                child: Row(
                  children: [
                    Expanded(child: filters),
                    if (desktop && data.services.isNotEmpty) admit,
                  ],
                ),
              ),
              Expanded(
                child: empty
                    ? Center(
                        child: EmptyState(
                          icon: AppIcons.bed,
                          title: data.showArchives
                              ? 'Aucun patient sorti'
                              : 'Aucun patient hospitalisé',
                          detail: data.services.isEmpty
                              ? "Votre compte n'a aucun service de soins."
                              : 'Aucun séjour ne correspond aux filtres sélectionnés.',
                          action: data.services.isEmpty ? null : admit,
                        ),
                      )
                    : data.showArchives
                    ? ListView.builder(
                        itemCount: data.archives.length,
                        itemBuilder: (context, index) =>
                            ArchivedPatientRow(stay: data.archives[index]),
                      )
                    : desktop
                    ? SplitPanes(
                        children: [
                          Pane(
                            child: ListView(
                              padding: const EdgeInsets.all(AppDimens.space16),
                              children: [
                                PatientTable(
                                  patients: data.patients,
                                  selectedId: data.selected?.admissionId,
                                ),
                              ],
                            ),
                          ),
                          Pane(
                            width: AppDimens.patientPaneWidth,
                            divider: PaneDivider.left,
                            child: data.selected == null
                                ? const SizedBox.shrink()
                                : PatientPreview(file: data.selected!),
                          ),
                        ],
                      )
                    : ListView.separated(
                        itemCount: data.patients.length,
                        separatorBuilder: (_, _) => Divider(
                          height: AppDimens.borderThin,
                          color: context.palette.line,
                        ),
                        itemBuilder: (context, index) =>
                            PatientList(patients: [data.patients[index]]),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
