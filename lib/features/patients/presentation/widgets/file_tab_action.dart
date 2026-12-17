import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/access/app_access.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/widgets/access/access_gate.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import '../../domain/entities/patients_data.dart';
import 'clinical_followup_sheet.dart';

/// Action du bas propre à l'onglet, uniquement avec les droits d'ajout.
class FileTabAction extends StatelessWidget {
  const FileTabAction({super.key, required this.file, required this.tab});

  final PatientFile file;
  final int tab;

  @override
  Widget build(BuildContext context) {
    if (file.archived) return const SizedBox.shrink();
    return switch (tab) {
      0 || 1 => AccessGate(
        action: AppAction.recordVitals,
        child: AppButton(
          size: AppButtonSize.large,
          icon: AppIcons.vitalSigns,
          label: 'Nouveau relevé',
          onPressed: () => context.push(AppRoutes.vitalsNew),
        ),
      ),
      2 when file.canStartClinical => AccessGate(
        action: AppAction.writeNotes,
        child: AppButton(
          size: AppButtonSize.large,
          icon: AppIcons.add,
          label: 'Ajouter un suivi clinique',
          onPressed: () => ClinicalFollowupSheet.show(
            context,
            file.admissionId,
            sections: file.clinicalSections,
          ),
        ),
      ),
      3 => AccessGate(
        action: AppAction.requestExam,
        child: AppButton(
          size: AppButtonSize.large,
          icon: AppIcons.add,
          label: 'Demander un examen',
          onPressed: () => context.push(AppRoutes.labRequest),
        ),
      ),
      4 => AccessGate(
        action: AppAction.writeNotes,
        child: AppButton(
          size: AppButtonSize.large,
          icon: AppIcons.edit,
          label: 'Créer une note',
          onPressed: () =>
              context.push('${AppRoutes.handoverThread}?compose=note'),
        ),
      ),
      _ => const SizedBox.shrink(),
    };
  }
}
