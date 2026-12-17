import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/access/app_access.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/access/access_gate.dart';
import 'package:lopitalo/core/widgets/buttons/app_icon_button.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/feedback/empty_state.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';
import '../../domain/entities/clinical_followup.dart';
import '../../domain/entities/patients_data.dart';
import 'clinical_followup_sheet.dart';

/// Valeurs à jour, rassemblées dans un seul bloc.
class ClinicalFollowupSummary extends StatelessWidget {
  const ClinicalFollowupSummary({super.key, required this.file});
  final PatientFile file;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionHeader(
        title: 'Suivi clinique',
        action: file.canStartClinical && context.allows(AppAction.writeNotes)
            ? 'Ajouter'
            : null,
        onAction: () => ClinicalFollowupSheet.show(
          context,
          file.admissionId,
          sections: file.clinicalSections,
        ),
      ),
      if (file.clinicalSummary.isNotEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppDimens.space16),
          child: AppCard(
            child: Column(
              children: [
                for (final entry in file.clinicalSummary)
                  ClinicalEntryCard(entry: entry, file: file),
              ],
            ),
          ),
        ),
    ],
  );
}

/// Une carte par fiche datée ; l'ouverture ne charge pas de données distantes.
class ClinicalFollowupView extends StatelessWidget {
  const ClinicalFollowupView({super.key, required this.file});
  final PatientFile file;

  @override
  Widget build(BuildContext context) {
    final canAdd =
        file.canStartClinical && context.allows(AppAction.writeNotes);
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: AppDimens.fabClearance),
      itemCount: file.clinicalSheets.length + 1,
      itemBuilder: (context, index) {
        if (index > 0) {
          final sheet = file.clinicalSheets[index - 1];
          return ClinicalSheetCard(
            key: ValueKey(sheet.id),
            sheet: sheet,
            file: file,
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionHeader(title: 'Évolution clinique'),
            if (file.clinicalSheets.isEmpty)
              EmptyState(
                icon: AppIcons.document,
                title: 'Aucun suivi clinique',
                detail: canAdd
                    ? 'Ajoutez une fiche pour renseigner le suivi clinique.'
                    : null,
              ),
          ],
        );
      },
    );
  }
}

class ClinicalSheetCard extends StatefulWidget {
  const ClinicalSheetCard({super.key, required this.sheet, required this.file});
  final ClinicalFollowupSheetData sheet;
  final PatientFile file;

  @override
  State<ClinicalSheetCard> createState() => _ClinicalSheetCardState();
}

class _ClinicalSheetCardState extends State<ClinicalSheetCard> {
  bool _expanded = false;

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
          AppCard(
            padding: EdgeInsets.zero,
            onTap: () => setState(() => _expanded = !_expanded),
            semanticLabel: 'Fiche du ${widget.sheet.date}',
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Fiche du ${widget.sheet.date}',
                    style: context.text.titleMedium,
                  ),
                ),
                AppIconButton(
                  icon: _expanded
                      ? AppIcons.chevronDown
                      : AppIcons.chevronRight,
                  label: _expanded ? 'Replier la fiche' : 'Ouvrir la fiche',
                  onPressed: () => setState(() => _expanded = !_expanded),
                ),
              ],
            ),
          ),
          if (_expanded)
            for (final entry in widget.sheet.entries)
              ClinicalEntryCard(
                entry: entry,
                file: widget.file,
                showBefore: true,
              ),
        ],
      ),
    ),
  );
}

/// Une rubrique dans une fiche ou dans le résumé.
class ClinicalEntryCard extends StatelessWidget {
  const ClinicalEntryCard({
    super.key,
    required this.entry,
    required this.file,
    this.showBefore = false,
  });
  final ClinicalEntry entry;
  final PatientFile file;
  final bool showBefore;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppDimens.space8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(entry.section.label, style: context.text.titleMedium),
            ),
            if (file.canAddClinical &&
                entry.section != ClinicalSection.priority)
              AccessGate(
                action: AppAction.writeNotes,
                child: AppIconButton(
                  icon: AppIcons.edit,
                  label: 'Modifier ${entry.section.label}',
                  onPressed: () => ClinicalFollowupSheet.show(
                    context,
                    file.admissionId,
                    entry: entry,
                  ),
                ),
              ),
          ],
        ),
        if (showBefore && entry.before != null) ...[
          Text('Avant', style: context.text.subtitle),
          Text(entry.before!, style: context.text.bodyInk),
          const SizedBox(height: AppDimens.space8),
          Text('Après', style: context.text.subtitle),
        ],
        Text(entry.content, style: context.text.bodyInk),
        const SizedBox(height: AppDimens.space8),
        Text(entry.meta, style: context.text.subtitle),
      ],
    ),
  );
}
