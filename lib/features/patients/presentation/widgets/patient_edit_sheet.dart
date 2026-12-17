import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/core/widgets/forms/app_phone_input.dart';
import 'package:lopitalo/core/widgets/forms/segmented_control.dart';
import 'package:lopitalo/core/widgets/overlays/app_sheet.dart';
import 'package:lopitalo/core/widgets/overlays/sheet_actions.dart';
import '../../domain/entities/patients_data.dart';
import '../bloc/patients_bloc.dart';

/// Correction des informations du patient, préremplies depuis le dossier.
class PatientEditSheet extends StatefulWidget {
  const PatientEditSheet({super.key, required this.input});
  final PatientEditInput input;

  static Future<void> show(BuildContext context, PatientEditInput input) {
    final bloc = context.read<PatientsBloc>();
    return showAppSheet<void>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: bloc,
        child: PatientEditSheet(input: input),
      ),
    );
  }

  @override
  State<PatientEditSheet> createState() => _PatientEditSheetState();
}

class _PatientEditSheetState extends State<PatientEditSheet> {
  late String _lastName = widget.input.lastName;
  late String _firstName = widget.input.firstName;
  late int _sex = widget.input.sex;
  late String _age = widget.input.age;
  late String? _phone = widget.input.contactPhone;
  late String _reason = widget.input.reason;
  late String? _history = widget.input.history;

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<PatientsBloc, PatientsState>(
    listenWhen: (a, b) =>
        a.actionStatus == LoadStatus.loading &&
        b.action == PatientAction.edit &&
        b.actionStatus == LoadStatus.success,
    listener: (context, _) => Navigator.of(context).pop(),
    buildWhen: (a, b) =>
        a.actionStatus != b.actionStatus || a.actionFailure != b.actionFailure,
    builder: (context, state) {
      final saving = state.actionStatus == LoadStatus.loading;
      return PopScope(
        canPop: !saving,
        child: AppSheet(
          children: [
            Text('Modifier le patient', style: context.text.titleLarge),
            AppField(
              label: 'Nom',
              required: true,
              child: AppInput(
                initialValue: _lastName,
                onChanged: (v) => _lastName = v,
              ),
            ),
            AppField(
              label: 'Prénom',
              required: true,
              child: AppInput(
                initialValue: _firstName,
                onChanged: (v) => _firstName = v,
              ),
            ),
            AppField(
              label: 'Sexe',
              required: !widget.input.allowUnknownSex,
              child: SegmentedControl(
                labels: [
                  'Homme',
                  'Femme',
                  if (widget.input.allowUnknownSex) 'Non renseigné',
                ],
                selected: _sex < 0 && widget.input.allowUnknownSex ? 2 : _sex,
                onChanged: (v) => setState(() => _sex = v == 2 ? -1 : v),
              ),
            ),
            AppField(
              label: 'Âge',
              required: true,
              child: AppInput(
                initialValue: _age,
                onChanged: (v) => _age = v,
                mono: true,
                unit: 'ans',
                keyboardType: TextInputType.number,
              ),
            ),
            AppField(
              label: "Téléphone d'un proche",
              child: AppPhoneInput(
                initialValue: _phone,
                onChanged: (v) => _phone = v?.international,
              ),
            ),
            AppField(
              label: "Motif d'hospitalisation",
              required: true,
              child: AppInput(
                initialValue: _reason,
                multiline: true,
                onChanged: (v) => _reason = v,
              ),
            ),
            AppField(
              label: 'Antécédents, allergies',
              hint: 'Facultatif. Visible de toute l’équipe.',
              child: AppInput(
                initialValue: _history,
                multiline: true,
                onChanged: (v) => _history = v,
              ),
            ),
            if (state.action == PatientAction.edit &&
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
                          PatientUpdated(
                            PatientEditInput(
                              allowUnknownSex: widget.input.allowUnknownSex,
                              admissionId: widget.input.admissionId,
                              lastName: _lastName,
                              firstName: _firstName,
                              sex: _sex,
                              age: _age,
                              contactPhone: _phone,
                              reason: _reason,
                              history: _history,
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
