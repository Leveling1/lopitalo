import 'package:lopitalo/core/clinical/counted.dart';
import 'package:lopitalo/core/access/app_access.dart';
import 'package:lopitalo/core/widgets/access/access_gate.dart';
import 'package:lopitalo/core/widgets/navigation/app_tabs.dart';
import '../widgets/patient_transmissions_list.dart';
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
class PatientsScreen extends StatefulWidget {
  const PatientsScreen({super.key});

  @override
  State<PatientsScreen> createState() => _PatientsScreenState();
}

class _PatientsScreenState extends State<PatientsScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final desktop = AppLayout.of(context).isDesktop;
    return PatientsBuilder(
      builder: (context, data) {
        final filters = PatientFilters(data: data, showStatus: _tab == 0);
        final empty = data.showArchives
            ? data.archives.isEmpty
            : data.patients.isEmpty;
        // Admettre : seulement avec le droit, et un service de soins.
        final canAdmit =
            context.allows(AppAction.admitPatient) && data.services.isNotEmpty;
        final admit = AppButton(
          label: 'Admettre',
          icon: AppIcons.add,
          onPressed: () => context.push(AppRoutes.admission),
        );
        return AppPage(
          navigation: true,
          fab: !desktop && !empty && canAdmit
              ? AppFab(
                  icon: AppIcons.add,
                  label: 'Admettre',
                  semanticLabel: 'Admettre un patient',
                  onPressed: () => context.push(AppRoutes.admission),
                )
              : null,
          topBar: MainTopBar(
            title: data.listTitle,
            subtitle: _tab == 1
                ? '${data.service} · ${counted(data.transmissions.length, 'transmission')}'
                : '${data.service} · ${counted(data.showArchives ? data.archiveCount : data.patients.length, 'affiché')}',
            desktopTitle: data.listTitle,
            search: !data.showArchives,
            serviceSelector: false,
          ),
          body: Column(
            children: [
              AppTabs(
                labels: const ['Suivi', 'Transmissions'],
                expand: true,
                selected: _tab,
                onChanged: (tab) => setState(() => _tab = tab),
              ),
              Padding(
                padding: const EdgeInsets.all(AppDimens.space16),
                child: Row(
                  children: [
                    Expanded(child: filters),
                    if (desktop && canAdmit) admit,
                  ],
                ),
              ),
              Expanded(
                child: _tab == 1
                    ? PatientTransmissionsList(entries: data.transmissions)
                    : empty
                    ? Center(
                        child: EmptyState(
                          icon: AppIcons.bed,
                          title: data.showArchives
                              ? 'Aucun patient sorti'
                              : 'Aucun patient hospitalisé',
                          detail: data.services.isEmpty
                              ? "Votre compte n'a aucun service de soins."
                              : 'Aucun séjour ne correspond aux filtres sélectionnés.',
                          action: canAdmit ? admit : null,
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
