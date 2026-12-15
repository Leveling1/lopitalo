import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/forms/priority_option.dart';
import 'package:lopitalo/core/widgets/overlays/app_sheet.dart';
import 'package:lopitalo/core/widgets/overlays/sheet_actions.dart';
import '../../domain/entities/clinical_followup.dart';
import '../../domain/entities/patients_data.dart';
import '../bloc/patients_bloc.dart';

/// Choix du statut depuis le menu du dossier, confirmé avant enregistrement.
class PatientStatusSheet extends StatefulWidget {
  const PatientStatusSheet({super.key, required this.file});

  final PatientFile file;

  static Future<void> show(BuildContext context, PatientFile file) {
    final bloc = context.read<PatientsBloc>();
    return showAppSheet<void>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: bloc,
        child: PatientStatusSheet(file: file),
      ),
    );
  }

  @override
  State<PatientStatusSheet> createState() => _PatientStatusSheetState();
}

class _PatientStatusSheetState extends State<PatientStatusSheet> {
  late String? _priorityId = widget.file.priorityId;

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
      final saving = state.actionStatus == LoadStatus.loading;
      return PopScope(
        canPop: !saving,
        child: AppSheet(
          children: [
            Text('Modifier le statut', style: context.text.titleLarge),
            Text(
              'Choisissez le nouveau statut du patient, puis validez la modification.',
              style: context.text.subtitle,
            ),
            for (final level in widget.file.priorityLevels)
              PriorityOption(
                label: level.label,
                detail: level.alarm,
                tone: level.tone,
                selected: _priorityId == level.id,
                onTap: saving
                    ? () {}
                    : () => setState(() => _priorityId = level.id),
              ),
            if (state.action == PatientAction.clinical &&
                state.actionStatus == LoadStatus.failure)
              Text(
                state.actionFailure?.message ?? 'Modification impossible.',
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
                  label: 'Valider la modification',
                  isLoading: saving,
                  onPressed: saving
                      ? null
                      : () => context.read<PatientsBloc>().add(
                          ClinicalFollowupAdded(
                            ClinicalFollowupInput(
                              widget.file.admissionId,
                              {},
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
