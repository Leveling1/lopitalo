import 'package:lopitalo/core/widgets/access/access_gate.dart';
import 'package:lopitalo/core/access/app_access.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/widgets/feedback/empty_state.dart';
import 'package:lopitalo/features/patients/presentation/bloc/patients_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/buttons/app_fab.dart';
import 'package:lopitalo/core/widgets/buttons/app_icon_button.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_layout.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/navigation/app_tabs.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/patients/presentation/widgets/patient_file_actions.dart';
import 'package:lopitalo/features/patients/presentation/widgets/file_tabs.dart';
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
          body: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppTabs(
                    labels: [
                      'Résumé',
                      'Constantes',
                      'Suivi clinique',
                      'Examens',
                      'Notes',
                      'Suivi clinique',
                      if (wide && context.allows(AppAction.readAudit))
                        'Historique',
                    ],
                    selected: _tab,
                    horizontalPadding: wide
                        ? AppDimens.space16
                        : AppDimens.space8,
                    onChanged: (i) => setState(() => _tab = i),
                  ),
                  Expanded(
                    child: wide && _tab == 0
                        ? FilePanes(file: file)
                        : FileTabBody(file: file, tab: _tab),
                  ),
                ],
              ),
              if (!file.archived && context.allows(AppAction.recordVitals))
                Positioned(
                  right: wide ? AppDimens.space24 : AppDimens.space16,
                  bottom: wide ? AppDimens.space36 : AppDimens.space16,
                  child: AppFab(
                    icon: AppIcons.vitalSigns,
                    label: wide ? 'Nouveau relevé' : 'Relevé',
                    onPressed: () => context.push(AppRoutes.vitalsNew),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
