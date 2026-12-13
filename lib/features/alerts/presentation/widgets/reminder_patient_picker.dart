import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/overlays/app_sheet.dart';
import 'package:lopitalo/features/alerts/domain/entities/alerts_data.dart';
import 'package:lopitalo/features/alerts/presentation/bloc/alerts_bloc.dart';

/// Choisir un patient du service sans changer le dossier ouvert.
class ReminderPatientPicker extends StatelessWidget {
  const ReminderPatientPicker({
    super.key,
    required this.data,
    required this.draft,
  });
  final AlertsData data;
  final ReminderDraft draft;

  @override
  Widget build(BuildContext context) {
    final selected = data.reminderPatients
        .where(
          (p) => p.admissionId == (draft.admissionId ?? data.openAdmissionId),
        )
        .firstOrNull;
    return AppInput(
      key: ValueKey(selected?.admissionId),
      initialValue: selected?.label,
      placeholder: 'Choisir un patient',
      leadingIcon: AppIcons.user,
      trailingIcon: AppIcons.chevronDown,
      onTap: () async {
        final bloc = context.read<AlertsBloc>();
        final id = await showAppSheet<String>(
          context: context,
          builder: (sheetContext) => AppSheet(
            children: [
              const SectionHeader(title: 'Choisir un patient'),
              SizedBox(
                height: AppDimens.paneDetail,
                child: ListView.builder(
                  itemCount: data.reminderPatients.length,
                  itemBuilder: (_, i) {
                    final patient = data.reminderPatients[i];
                    return ListRow(
                      title: patient.label,
                      highlighted: patient.admissionId == selected?.admissionId,
                      onTap: () =>
                          Navigator.of(sheetContext).pop(patient.admissionId),
                    );
                  },
                ),
              ),
            ],
          ),
        );
        if (id != null && context.mounted) {
          bloc.add(AlertReminderDraftChanged(admissionId: id));
        }
      },
    );
  }
}
