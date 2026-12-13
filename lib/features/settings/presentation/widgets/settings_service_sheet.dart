import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/core/widgets/forms/app_dropdown.dart';
import 'package:lopitalo/core/widgets/overlays/app_sheet.dart';
import '../../domain/entities/settings_data.dart';
import '../bloc/settings_bloc.dart';

class SettingsServiceSheet extends StatefulWidget {
  const SettingsServiceSheet({super.key, this.service});
  final SettingsService? service;

  static Future<void> open(
    BuildContext context, {
    SettingsService? service,
  }) async {
    final bloc = context.read<SettingsBloc>();
    final result = await showAppSheet<SettingsService>(
      context: context,
      builder: (_) => SettingsServiceSheet(service: service),
    );
    if (result != null && !bloc.isClosed)
      bloc.add(SettingsServiceSaved(result));
  }

  @override
  State<SettingsServiceSheet> createState() => _SettingsServiceSheetState();
}

class _SettingsServiceSheetState extends State<SettingsServiceSheet> {
  late String _name = widget.service?.name ?? '';
  late String _shortName = widget.service?.shortName ?? '';
  late String _kind = widget.service?.kind ?? 'care';

  @override
  Widget build(BuildContext context) => AppSheet(
    children: [
      Text(
        widget.service == null ? 'Ajouter un service' : 'Modifier le service',
        style: context.text.headlineSmall,
      ),
      AppField(
        label: 'Nom du service',
        child: AppInput(
          initialValue: _name,
          onChanged: (value) => _name = value,
        ),
      ),
      AppField(
        label: 'Nom court',
        child: AppInput(
          initialValue: _shortName,
          onChanged: (value) => _shortName = value,
        ),
      ),
      if (widget.service == null)
        AppField(
          label: 'Type',
          child: AppDropdown(
            label: 'Type de service',
            value: _kind,
            options: const ['care', 'technical'],
            optionLabel: (value) =>
                value == 'care' ? 'Service de soins' : 'Plateau technique',
            onChanged: (value) => setState(() => _kind = value),
          ),
        ),
      AppButton(
        label: 'Enregistrer',
        onPressed: () => Navigator.of(context).pop(
          SettingsService(
            id: widget.service?.id ?? '',
            name: _name,
            shortName: _shortName,
            kind: _kind,
          ),
        ),
      ),
    ],
  );
}
