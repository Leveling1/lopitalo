import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/clinical/service_field.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/forms/app_dropdown.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/core/widgets/overlays/app_sheet.dart';
import 'package:lopitalo/core/widgets/overlays/sheet_actions.dart';

import '../../domain/entities/settings_data.dart';
import '../bloc/settings_bloc.dart';

class SettingsServiceFieldSheet extends StatefulWidget {
  const SettingsServiceFieldSheet({
    super.key,
    required this.serviceId,
    required this.kind,
    this.field,
  });

  final String serviceId;
  final ServiceFieldKind kind;
  final ServiceField? field;

  static Future<void> open(
    BuildContext context, {
    required String serviceId,
    required ServiceFieldKind kind,
    ServiceField? field,
  }) {
    final bloc = context.read<SettingsBloc>();
    return showAppSheet<void>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: bloc,
        child: SettingsServiceFieldSheet(
          serviceId: serviceId,
          kind: kind,
          field: field,
        ),
      ),
    );
  }

  @override
  State<SettingsServiceFieldSheet> createState() =>
      _SettingsServiceFieldSheetState();
}

class _SettingsServiceFieldSheetState extends State<SettingsServiceFieldSheet> {
  late String _label = widget.field?.label ?? '';
  late String _unit = widget.field?.unit ?? '';
  bool _unitEdited = false;
  String _decimals = '0';
  bool _submitted = false;

  void _submit({required bool enabled}) {
    _submitted = true;
    final field = widget.field;
    context.read<SettingsBloc>().add(
      SettingsServiceSaved(
        SettingsServiceFieldEdit(
          widget.serviceId,
          widget.kind,
          ServiceField(
            code: field?.code ?? '',
            label: enabled ? _label : field!.label,
            unit: _unit,
            decimals: field?.decimals ?? int.parse(_decimals),
            enabled: enabled,
          ),
          measurementUnit: enabled && _unitEdited ? _unit : null,
        ),
      ),
    );
  }

  Future<void> _confirmRemoval() async {
    final confirmed = await showAppDialog<bool>(
      context: context,
      children: [
        Text('Retirer le champ ?', style: context.text.titleLarge),
        Text(
          '« ${widget.field!.label} » disparaîtra des nouvelles saisies du service. '
          'Les données déjà enregistrées resteront dans l’historique.',
          style: context.text.bodyInk,
        ),
        SheetActions(
          children: [
            AppButton(
              label: 'Annuler',
              style: AppButtonStyle.secondary,
              onPressed: () => Navigator.of(context).pop(false),
            ),
            AppButton(
              label: 'Retirer',
              style: AppButtonStyle.danger,
              onPressed: () => Navigator.of(context).pop(true),
            ),
          ],
        ),
      ],
    );
    if (confirmed == true && mounted) _submit(enabled: false);
  }

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<SettingsBloc, SettingsState>(
        listenWhen: (a, b) => a.actionStatus != b.actionStatus,
        listener: (context, state) {
          if (_submitted && state.actionStatus == LoadStatus.success) {
            Navigator.of(context).pop();
          }
        },
        builder: (context, state) {
          final field = widget.field;
          final saving = state.actionStatus == LoadStatus.loading;
          final vital = widget.kind == ServiceFieldKind.vital;
          final title = field == null
              ? (vital
                    ? 'Ajouter une constante'
                    : 'Ajouter une rubrique clinique')
              : field.enabled
              ? (vital ? 'Modifier la constante' : 'Modifier le libellé')
              : 'Activer le champ';
          return PopScope(
            canPop: !saving,
            child: AppSheet(
              children: [
                Text(title, style: context.text.titleLarge),
                AppField(
                  label: 'Libellé',
                  child: AppInput(
                    initialValue: field?.label,
                    semanticLabel: 'Libellé',
                    onChanged: (value) => _label = value,
                  ),
                ),
                if (vital && (field?.canEditUnit ?? true))
                  AppField(
                    label: 'Unité de mesure (facultative)',
                    child: AppInput(
                      initialValue: field?.unit,
                      semanticLabel: 'Unité de mesure',
                      onChanged: (value) {
                        _unit = value;
                        _unitEdited = true;
                      },
                    ),
                  ),
                if (vital && field != null && field.canEditUnit)
                  Text(
                    'Les relevés précédents gardent leur unité.',
                    style: context.text.subtitle,
                  ),
                if (vital && field == null)
                  AppField(
                    label: 'Nombre de décimales',
                    child: AppDropdown(
                      label: 'Nombre de décimales',
                      value: _decimals,
                      options: const ['0', '1', '2'],
                      onChanged: (value) => setState(() => _decimals = value),
                    ),
                  ),
                if (_submitted && state.actionStatus == LoadStatus.failure)
                  Text(
                    state.failure?.message ?? 'Enregistrement impossible.',
                    style: context.text.bodyInk.copyWith(
                      color: context.palette.urgent,
                    ),
                  ),
                AppButton(
                  label: field?.enabled == false ? 'Activer' : 'Enregistrer',
                  isLoading: saving,
                  onPressed: saving ? null : () => _submit(enabled: true),
                ),
                if (field?.enabled == true)
                  AppButton(
                    label: 'Retirer du service',
                    style: AppButtonStyle.danger,
                    onPressed: saving ? null : _confirmRemoval,
                  ),
              ],
            ),
          );
        },
      );
}
