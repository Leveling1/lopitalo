import 'package:flutter/material.dart';
import 'package:lopitalo/core/widgets/feedback/empty_state.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_layout.dart';
import 'package:lopitalo/core/widgets/layout/pane.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/navigation/main_top_bar.dart';
import 'package:lopitalo/features/patients/presentation/widgets/patient_list.dart';
import 'package:lopitalo/features/patients/presentation/widgets/patients_builder.dart';

/// Patients hospitalisés du service.
class PatientsScreen extends StatelessWidget {
  const PatientsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final desktop = AppLayout.of(context).isDesktop;
    return PatientsBuilder(
      builder: (context, data) {
        final filters = PatientFilters(filters: data.filters);
        final admit = AppButton(
          label: 'Admettre',
          icon: AppIcons.add,
          onPressed: () => context.push(AppRoutes.admission),
        );
        return AppPage(
          navigation: true,
          topBar: MainTopBar(
            title: data.listTitle,
            subtitle: '${data.service} · ${data.patients.length} affichés',
            desktopTitle: data.listTitle == 'Patients'
                ? 'Patients hospitalisés'
                : data.listTitle,
            search: true,
          ),
          body: data.patients.isEmpty
              ? Center(
                  child: EmptyState(
                    icon: AppIcons.bed,
                    title: 'Aucun séjour à afficher',
                    detail: data.service.isEmpty
                        ? "Votre compte n'a aucun service de soins."
                        : 'Aucun séjour ne correspond au filtre sélectionné.',
                    action: data.service.isEmpty ? null : admit,
                  ),
                )
              : desktop
              ? SplitPanes(
                  children: [
                    Pane(
                      child: ListView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppDimens.space24,
                          vertical: AppDimens.space20,
                        ),
                        children: [
                          Row(
                            children: [
                              Expanded(child: filters),
                              admit,
                            ],
                          ),
                          const SizedBox(height: AppDimens.space12),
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
              : ListView(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(AppDimens.space16),
                      child: filters,
                    ),
                    PatientList(patients: data.patients),
                  ],
                ),
        );
      },
    );
  }
}
