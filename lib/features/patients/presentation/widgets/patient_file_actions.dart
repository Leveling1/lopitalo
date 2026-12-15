import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/access/app_access.dart';
import 'package:lopitalo/core/widgets/access/access_gate.dart';
import 'package:lopitalo/core/widgets/data/action_row.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/overlays/app_sheet.dart';
import '../../domain/entities/patients_data.dart';
import '../bloc/patients_bloc.dart';
import 'discharge_sheet.dart';
import 'patient_edit_sheet.dart';
import 'patient_status_sheet.dart';

/// Actions du dossier, selon les droits transmis par le bloc.
abstract final class PatientFileActions {
  static Future<void> show(BuildContext context, PatientFile file) async {
    final edit = file.editInput;
    final bloc = context.read<PatientsBloc>();
    final action = await showAppSheet<String>(
      context: context,
      builder: (sheetContext) => AppSheet(
        children: [
          if (edit != null)
            ActionRow(
              icon: AppIcons.edit,
              label: 'Modifier le patient',
              onTap: () => Navigator.of(sheetContext).pop('edit'),
            ),
          if (!file.archived &&
              file.canAddClinical &&
              file.priorityLevels.isNotEmpty)
            AccessGate(
              action: AppAction.admitPatient,
              child: AccessGate(
                action: AppAction.writeNotes,
                child: ActionRow(
                  icon: AppIcons.edit,
                  label: 'Modifier le statut',
                  onTap: () => Navigator.of(sheetContext).pop('status'),
                ),
              ),
            ),
          ActionRow(
            icon: AppIcons.bed,
            label: 'Faire sortir le patient',
            onTap: () => Navigator.of(sheetContext).pop('discharge'),
          ),
        ],
      ),
    );
    if (!context.mounted) return;
    if (action == 'edit' && edit != null) {
      await PatientEditSheet.show(context, edit);
    } else if (action == 'status') {
      await PatientStatusSheet.show(context, file);
    } else if (action == 'discharge') {
      await showAppSheet<void>(
        context: context,
        builder: (_) => BlocProvider.value(
          value: bloc,
          child: DischargeSheet(file: file),
        ),
      );
    }
  }
}
