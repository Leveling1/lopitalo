import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/core/widgets/forms/app_chip.dart';
import 'package:lopitalo/core/widgets/forms/toggles.dart';
import 'package:lopitalo/core/widgets/overlays/app_sheet.dart';
import 'package:lopitalo/core/widgets/overlays/sheet_actions.dart';
import '../../domain/entities/registration_draft.dart';
import '../../domain/usecases/edit_registration.dart';
import '../bloc/establishment_bloc.dart';
import 'registration_field.dart';

/// Valeurs de saisie temporaires ; le use case valide à l'enregistrement.
class RegistrationEditor extends StatefulWidget {
  const RegistrationEditor({
    super.key,
    required this.field,
    required this.values,
    this.index,
    this.rightLabels = const [],
    this.rights = const [],
    this.tone = PriorityTone.standard,
  });
  final RegistrationField field;
  final Map<String, String> values;
  final int? index;
  final List<String> rightLabels;
  final List<bool> rights;
  final PriorityTone tone;

  static Future<void> show(
    BuildContext context, {
    required RegistrationField field,
    required Map<String, String> values,
    int? index,
    List<String> rightLabels = const [],
    List<bool> rights = const [],
    PriorityTone tone = PriorityTone.standard,
  }) {
    final bloc = context.read<EstablishmentBloc>();
    return showAppSheet<void>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: bloc,
        child: RegistrationEditor(
          field: field,
          values: values,
          index: index,
          rightLabels: rightLabels,
          rights: rights,
          tone: tone,
        ),
      ),
    );
  }

  static void role(BuildContext context, RegistrationDraft data, {int? index}) {
    final role = index == null ? null : data.roles[index];
    show(
      context,
      field: RegistrationField.saveRole,
      index: index,
      values: {'name': role?.name ?? ''},
      rightLabels: data.rights,
      rights: role?.rights ?? List.filled(data.rights.length, false),
    );
  }

  static void level(
    BuildContext context,
    RegistrationDraft data, {
    int? index,
  }) {
    final level = index == null ? null : data.levels[index];
    show(
      context,
      field: RegistrationField.saveLevel,
      index: index,
      values: {'name': level?.label ?? '', 'delay': level?.alarm ?? '0'},
      tone: level?.tone ?? PriorityTone.standard,
    );
  }

  @override
  State<RegistrationEditor> createState() => _RegistrationEditorState();
}

class _RegistrationEditorState extends State<RegistrationEditor> {
  late final values = {...widget.values};
  late final rights = [...widget.rights];
  late var tone = widget.tone;
  bool _saving = false;
  void _save() {
    _saving = true;
    final Object value = switch (widget.field) {
      RegistrationField.saveRole => RoleDraft(
        name: values['name']!,
        summary: const [],
        rights: rights,
      ),
      RegistrationField.saveLevel => PriorityLevelDraft(
        label: values['name']!,
        tone: tone,
        alarm: values['delay']!,
      ),
      RegistrationField.addRoom || RegistrationField.saveBed => values,
      _ => values['name']!,
    };
    context.read<EstablishmentBloc>().add(
      RegistrationEdited(widget.field, value, index: widget.index),
    );
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocListener<EstablishmentBloc, EstablishmentState>(
    listenWhen: (a, b) => _saving && a.editRevision != b.editRevision,
    listener: (context, state) => Navigator.of(context).pop(),
    child: AppSheet(
      children: [
        Text(switch (widget.field) {
          RegistrationField.saveRole => 'Rôle et droits',
          RegistrationField.saveLevel => 'Niveau de priorité',
          RegistrationField.addRoom =>
            widget.index == null ? 'Ajouter une salle' : 'Modifier la salle',
          RegistrationField.saveBed => 'Modifier le lit',
          _ => 'Modifier le service',
        }, style: context.text.titleLarge),
        for (final entry in values.entries.where((e) => e.key != 'original'))
          RegistrationFieldView(
            field: 'editor.${entry.key}',
            label: switch (entry.key) {
              'delay' => 'Délai en minutes (0 : sans alarme)',
              'prefix' => 'Préfixe des lits',
              'count' => 'Nombre de lits',
              _ => 'Nom',
            },
            builder: (error) => AppInput(
              look: error ? AppInputLook.error : AppInputLook.normal,
              initialValue: entry.value,
              onChanged: (v) => values[entry.key] = v,
            ),
          ),
        for (var i = 0; i < widget.rightLabels.length; i++)
          Row(
            children: [
              AppCheckbox(
                value: rights[i],
                onChanged: (v) => setState(() => rights[i] = v),
              ),
              Expanded(
                child: Text(widget.rightLabels[i], style: context.text.body),
              ),
            ],
          ),
        if (widget.field == RegistrationField.saveLevel)
          ChipWrap(
            children: [
              for (final t in PriorityTone.values)
                AppChip(
                  label: switch (t) {
                    PriorityTone.standard => 'Standard',
                    PriorityTone.watch => 'À surveiller',
                    PriorityTone.urgent => 'Urgent',
                  },
                  selected: tone == t,
                  onTap: () => setState(() => tone = t),
                ),
            ],
          ),
        BlocBuilder<EstablishmentBloc, EstablishmentState>(
          builder: (context, state) => state.fieldErrors.isEmpty
              ? Text(state.message, style: context.text.hintError)
              : const SizedBox.shrink(),
        ),
        SheetActions(
          children: [
            AppButton(
              label: 'Annuler',
              style: AppButtonStyle.secondary,
              onPressed: () => Navigator.of(context).pop(),
            ),
            AppButton(
              label:
                  widget.field == RegistrationField.addRoom &&
                      widget.index == null
                  ? 'Ajouter'
                  : 'Enregistrer',
              onPressed: _save,
            ),
          ],
        ),
      ],
    ),
  );
}
