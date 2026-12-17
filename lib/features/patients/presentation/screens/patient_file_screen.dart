import 'package:lopitalo/core/widgets/access/access_gate.dart';
import 'package:lopitalo/core/access/app_access.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/widgets/feedback/app_loading.dart';
import 'package:lopitalo/core/widgets/feedback/empty_state.dart';
import 'package:lopitalo/features/patients/presentation/bloc/patients_bloc.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/buttons/app_icon_button.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_layout.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/navigation/app_tabs.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/patients/presentation/widgets/patient_file_actions.dart';
import 'package:lopitalo/features/patients/presentation/widgets/file_tabs.dart';
import 'package:lopitalo/features/patients/presentation/widgets/file_tab_action.dart';
import 'package:lopitalo/features/patients/presentation/widgets/patients_builder.dart';

/// Fiche d'un patient : séjour, alarme, dernières constantes.
class PatientFileScreen extends StatefulWidget {
  const PatientFileScreen({super.key});

  @override
  State<PatientFileScreen> createState() => _PatientFileScreenState();
}

class _PatientFileScreenState extends State<PatientFileScreen> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    // Ouverture tracée (fusionnée si la fiche vient d'être choisie).
    context.read<PatientsBloc>().add(const PatientFileOpened());
  }

  @override
  Widget build(BuildContext context) {
    final wide = !AppLayout.of(context).isPhone;
    return PatientsBuilder(
      builder: (context, data) {
        // Jamais l'ancien patient pendant que le nouveau dossier se charge.
        if (context.select<PatientsBloc, bool>((b) => b.state.opening)) {
          return const AppPage(
            topBar: AppTopBar(title: 'Patient', leading: TopBarLeading.back),
            body: AppLoading(),
          );
        }
        final file = data.selected;
        if (file == null) {
          return AppPage(
            topBar: const AppTopBar(
              title: 'Patient',
              leading: TopBarLeading.back,
            ),
            body: const Center(
              child: EmptyState(
                icon: AppIcons.bed,
                title: "Ce patient n'est plus hospitalisé",
                detail: 'Son séjour est dans les archives.',
              ),
            ),
          );
        }
        return AppPage(
          topBar: AppTopBar(
            title: file.name,
            subtitle:
                '${file.bed} · ${file.service} · dossier ${file.fileNumber}',
            leading: TopBarLeading.back,
            actions: [
              if (!file.archived && context.allows(AppAction.admitPatient))
                AppIconButton(
                  icon: AppIcons.moreVertical,
                  label: 'Plus',
                  onPressed: () => PatientFileActions.show(context, file),
                ),
            ],
          ),
          fab: FileTabAction(file: file, tab: _tab),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTabs(
                labels: [
                  'Résumé',
                  'Constantes',
                  'Suivi clinique',
                  'Examens',
                  'Notes',
                  if (context.allows(AppAction.readAudit)) 'Historique',
                ],
                selected: _tab,
                horizontalPadding: wide ? AppDimens.space16 : AppDimens.space8,
                onChanged: (i) => setState(() => _tab = i),
              ),
              Expanded(
                child: wide && _tab == 0
                    ? FilePanes(file: file)
                    : FileTabBody(file: file, tab: _tab),
              ),
            ],
          ),
        );
      },
    );
  }
}
