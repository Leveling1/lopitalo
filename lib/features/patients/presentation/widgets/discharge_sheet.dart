import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/features/patients/presentation/bloc/patients_bloc.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/core/widgets/forms/toggles.dart';
import 'package:lopitalo/core/widgets/overlays/app_sheet.dart';
import 'package:lopitalo/core/widgets/overlays/sheet_actions.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';

/// Faire sortir un patient : ce qui va se passer, type de sortie, date.
class DischargeSheet extends StatefulWidget {
  const DischargeSheet({super.key, required this.file});

  final PatientFile file;

  static Future<void> show(BuildContext context, PatientFile file) =>
      showAppSheet<void>(
        context: context,
        builder: (_) => DischargeSheet(file: file),
      );

  @override
  State<DischargeSheet> createState() => _DischargeSheetState();
}

class _DischargeSheetState extends State<DischargeSheet> {
  int _kind = 0;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final file = widget.file;
    final close = Navigator.of(context).pop;
    return AppSheet(
      children: [
        Text('Faire sortir ${file.name} ?', style: t.titleLarge),
        Text(
          'Le lit ${file.bed} devient libre. Le séjour passe dans les '
          'archives avec ses relevés et examens.',
          style: t.subtitle,
        ),
        Column(
          children: [
            for (var i = 0; i < file.dischargeKinds.length; i++)
              RadioRow(
                label: file.dischargeKinds[i],
                selected: i == _kind,
                onTap: () => setState(() => _kind = i),
              ),
          ],
        ),
        AppField(
          label: 'Date et heure',
          child: AppInput(
            initialValue: file.dischargeDate,
            mono: true,
            look: AppInputLook.readOnly,
          ),
        ),
        SheetActions(
          children: [
            AppButton(
              label: 'Annuler',
              style: AppButtonStyle.secondary,
              onPressed: close,
            ),
            AppButton(
              label: 'Faire sortir',
              onPressed: file.dischargeKinds.isEmpty
                  ? null
                  : () {
                      context.read<PatientsBloc>().add(
                        PatientDischarged(file.dischargeKinds[_kind]),
                      );
                      close();
                    },
            ),
          ],
        ),
      ],
    );
  }
}
