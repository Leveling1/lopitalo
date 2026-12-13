import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/feedback/empty_state.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';
import '../../domain/entities/clinical_followup.dart';
import '../../domain/entities/patients_data.dart';
import 'clinical_followup_sheet.dart';

/// Dernière observation de chaque rubrique renseignée.
class ClinicalFollowupSummary extends StatelessWidget {
  const ClinicalFollowupSummary({super.key, required this.file});
  final PatientFile file;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionHeader(
        title: 'Suivi clinique',
        action: file.canAddClinical ? 'Ajouter' : null,
        onAction: file.canAddClinical
            ? () => ClinicalFollowupSheet.show(context, file.admissionId)
            : null,
      ),
      for (final entry in file.clinicalSummary) ClinicalEntryCard(entry: entry),
    ],
  );
}

/// Historique du séjour, affiché au fur et à mesure du défilement.
class ClinicalFollowupView extends StatelessWidget {
  const ClinicalFollowupView({super.key, required this.file});
  final PatientFile file;

  @override
  Widget build(BuildContext context) => ListView.builder(
    padding: const EdgeInsets.only(bottom: AppDimens.fabClearance),
    itemCount: file.clinicalHistory.length + 1,
    itemBuilder: (context, index) {
      if (index > 0) {
        return ClinicalEntryCard(entry: file.clinicalHistory[index - 1]);
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(title: 'Évolution clinique'),
          if (file.canAddClinical)
            Padding(
              padding: const EdgeInsets.all(AppDimens.space16),
              child: AppButton(
                label: 'Ajouter au suivi clinique',
                onPressed: () =>
                    ClinicalFollowupSheet.show(context, file.admissionId),
              ),
            ),
          if (file.clinicalHistory.isEmpty)
            const EmptyState(
              icon: AppIcons.document,
              title: 'Aucun suivi clinique',
              detail:
                  'Les observations ajoutées apparaîtront ici, de la plus '
                  'récente à la plus ancienne.',
            ),
        ],
      );
    },
  );
}

class ClinicalEntryCard extends StatelessWidget {
  const ClinicalEntryCard({super.key, required this.entry});
  final ClinicalEntry entry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppDimens.space16,
      AppDimens.space0,
      AppDimens.space16,
      AppDimens.space12,
    ),
    child: AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(entry.section.label, style: context.text.titleMedium),
          const SizedBox(height: AppDimens.space6),
          Text(entry.content, style: context.text.bodyInk),
          const SizedBox(height: AppDimens.space8),
          Text(entry.meta, style: context.text.subtitle),
        ],
      ),
    ),
  );
}
