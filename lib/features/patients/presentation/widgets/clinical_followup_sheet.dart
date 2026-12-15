import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/core/widgets/overlays/app_sheet.dart';
import 'package:lopitalo/core/widgets/overlays/sheet_actions.dart';
import '../../domain/entities/clinical_followup.dart';
import 'package:lopitalo/core/widgets/forms/priority_option.dart';
import '../bloc/patients_bloc.dart';

/// Saisie partielle : les champs vides ne remplacent aucune observation.
class ClinicalFollowupSheet extends StatefulWidget {
  const ClinicalFollowupSheet({super.key, required this.admissionId});
  final String admissionId;

  static Future<void> show(BuildContext context, String admissionId) {
    final bloc = context.read<PatientsBloc>();
    return showAppSheet<void>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: bloc,
        child: ClinicalFollowupSheet(admissionId: admissionId),
      ),
    );
  }

  @override
  State<ClinicalFollowupSheet> createState() => _ClinicalFollowupSheetState();
}

class _ClinicalFollowupSheetState extends State<ClinicalFollowupSheet> {
  String? _priorityId;
  final _values = <ClinicalSection, String>{};

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<PatientsBloc, PatientsState>(
    listenWhen: (previous, current) =>
        previous.actionStatus == LoadStatus.loading &&
        current.action == PatientAction.clinical &&
        current.actionStatus == LoadStatus.success,
    listener: (context, _) => Navigator.of(context).pop(),
    buildWhen: (previous, current) =>
        previous.actionStatus != current.actionStatus ||
        previous.actionFailure != current.actionFailure,
    builder: (context, state) {
      final file = state.data?.selected;
      final saving = state.actionStatus == LoadStatus.loading;
      return PopScope(
        canPop: !saving,
        child: AppSheet(
          children: [
            Text('Ajouter au suivi clinique', style: context.text.titleLarge),
            Text(
              'Renseignez une ou plusieurs rubriques. Chaque ajout est daté '
              'et conservé dans l’historique.',
              style: context.text.subtitle,
            ),
            if (file != null && file.priorityLevels.isNotEmpty) ...[
              Text('Statut du patient', style: context.text.titleMedium),
              for (final level in file.priorityLevels)
                PriorityOption(
                  label: level.label,
                  detail: level.alarm,
                  tone: level.tone,
                  selected: (_priorityId ?? file.priorityId) == level.id,
                  onTap: saving
                      ? () {}
                      : () => setState(() => _priorityId = level.id),
                ),
            ],
            for (final section in ClinicalSection.values.where(
              (s) => s != ClinicalSection.priority,
            ))
              AppField(
                label: section.label,
                child: AppInput(
                  multiline: true,
                  semanticLabel: section.label,
                  onChanged: (value) => _values[section] = value,
                ),
              ),
            if (state.action == PatientAction.clinical &&
                state.actionStatus == LoadStatus.failure)
              Text(
                state.actionFailure?.message ?? 'Enregistrement impossible.',
                style: context.text.bodyInk.copyWith(
                  color: context.palette.urgent,
                ),
              ),
            SheetActions(
              children: [
                AppButton(
                  label: 'Annuler',
                  style: AppButtonStyle.secondary,
                  onPressed: saving ? null : () => Navigator.of(context).pop(),
                ),
                AppButton(
                  label: 'Enregistrer',
                  isLoading: saving,
                  onPressed: saving
                      ? null
                      : () => context.read<PatientsBloc>().add(
                          ClinicalFollowupAdded(
                            ClinicalFollowupInput(
                              widget.admissionId,
                              _values,
                              priorityId: _priorityId,
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
}
