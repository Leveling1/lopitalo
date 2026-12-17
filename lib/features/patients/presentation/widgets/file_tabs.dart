import 'package:lopitalo/core/widgets/access/access_gate.dart';
import 'package:lopitalo/core/access/app_access.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/pane.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';
import 'package:lopitalo/features/patients/presentation/widgets/file_parts.dart';

import 'clinical_followup_view.dart';
import 'admission_details.dart';

/// Dernière note de transmission.
class LastNote extends StatelessWidget {
  const LastNote({super.key, required this.file});

  final PatientFile file;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionHeader(
        title: 'Dernière note',
        action: 'Tout voir',
        onAction: () => context.push(AppRoutes.handoverThread),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppDimens.space16),
        child: AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(file.noteMeta, style: context.text.subtitle),
              const SizedBox(height: AppDimens.space6),
              Text(file.note, style: context.text.bodyInk),
            ],
          ),
        ),
      ),
    ],
  );
}

/// Antécédents et allergies, visibles de toute l'équipe dès l'ouverture.
class MedicalHistoryCard extends StatelessWidget {
  const MedicalHistoryCard({super.key, required this.file});

  final PatientFile file;

  @override
  Widget build(BuildContext context) => AdmissionDetails(
    title: 'Antécédents et allergies',
    details: file.medicalHistory,
  );
}

/// Contenu d'un onglet de la fiche sur téléphone.
class FileTabBody extends StatelessWidget {
  const FileTabBody({super.key, required this.file, required this.tab});

  final PatientFile file;
  final int tab;

  @override
  Widget build(BuildContext context) {
    if (tab == 2) return ClinicalFollowupView(file: file);
    final children = switch (tab) {
      0 => [
        FileHeader(file: file),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimens.space16,
            AppDimens.space12,
            AppDimens.space16,
            AppDimens.space0,
          ),
          child: FileAlarm(file: file),
        ),
        MedicalHistoryCard(file: file),
        LastReading(file: file),
        ClinicalFollowupSummary(file: file),
        AdmissionDetails(details: file.admissionDetails),
      ],
      1 => [
        LastReading(file: file),
        Padding(
          padding: const EdgeInsets.all(AppDimens.space16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppButton(
                label: 'Voir les courbes',
                icon: AppIcons.vitalSigns,
                style: AppButtonStyle.secondary,
                onPressed: () => context.push(AppRoutes.vitals),
              ),
              const SizedBox(height: AppDimens.space10),
              AppButton(
                label: 'Historique des relevés',
                style: AppButtonStyle.secondary,
                onPressed: () => context.push(AppRoutes.vitalsHistory),
              ),
            ],
          ),
        ),
      ],
      3 => [FileExams(file: file)],
      4 => [LastNote(file: file)],
      _ => [
        AccessGate(
          action: AppAction.readAudit,
          child: Padding(
            padding: const EdgeInsets.all(AppDimens.space16),
            child: AppButton(
              label: "Ouvrir l'historique du dossier",
              style: AppButtonStyle.secondary,
              onPressed: () => context.push(AppRoutes.auditRecord),
            ),
          ),
        ),
      ],
    };
    return ListView(
      padding: const EdgeInsets.only(bottom: AppDimens.fabClearance),
      children: children,
    );
  }
}

/// Fiche sur grand écran : identité et séjour à gauche, détail à droite.
class FilePanes extends StatelessWidget {
  const FilePanes({super.key, required this.file});

  final PatientFile file;

  @override
  Widget build(BuildContext context) => SplitPanes(
    children: [
      Pane(
        width: AppDimens.filePaneWidth,
        divider: PaneDivider.right,
        child: ListView(
          children: [
            FileHeader(file: file),
            Padding(
              padding: const EdgeInsets.all(AppDimens.space16),
              child: FileAlarm(file: file),
            ),
            MedicalHistoryCard(file: file),
          ],
        ),
      ),
      Pane(
        child: ListView(
          padding: const EdgeInsets.only(bottom: AppDimens.fabClearance),
          children: [
            LastReading(file: file),
            ClinicalFollowupSummary(file: file),
            AdmissionDetails(details: file.admissionDetails),
            FileExams(
              file: file,
              onRequest: file.archived || !context.allows(AppAction.requestExam)
                  ? null
                  : () => context.push(AppRoutes.labRequest),
            ),
            LastNote(file: file),
          ],
        ),
      ),
    ],
  );
}
