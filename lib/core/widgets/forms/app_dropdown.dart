import 'dart:async';
import 'package:flutter/material.dart';
import '../../animations/press/pressable.dart';
import '../../bloc/debounce.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../data/list_row.dart';
import '../icons/app_icon.dart';
import '../overlays/app_sheet.dart';
import 'app_input.dart';

/// Liste de choix avec recherche, disponible sans réseau.
class AppDropdown extends StatelessWidget {
  const AppDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.optionLabel,
    this.error = false,
  });
  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String> onChanged;
  final String Function(String)? optionLabel;
  final bool error;

  @override
  Widget build(BuildContext context) => Pressable(
    semanticLabel:
        '$label : ${value.isEmpty ? 'Choisir' : optionLabel?.call(value) ?? value}${error ? ', erreur' : ''}',
    onTap: options.isEmpty
        ? null
        : () async {
            final selected = await showAppSheet<String>(
              context: context,
              builder: (_) => _DropdownChoices(
                label: label,
                value: value,
                options: options,
                optionLabel: optionLabel,
              ),
            );
            if (selected != null) onChanged(selected);
          },
    builder: (context, _) => Container(
      constraints: const BoxConstraints(minHeight: AppDimens.inputHeight),
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimens.inputPaddingH,
        vertical: AppDimens.space12,
      ),
      decoration: AppShapes.box(
        color: context.palette.surface,
        borderColor: error ? context.palette.urgent : context.palette.line,
        borderWidth: error ? AppDimens.borderStrong : AppDimens.border,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              value.isEmpty ? 'Choisir' : optionLabel?.call(value) ?? value,
              style: context.text.input,
            ),
          ),
          const SizedBox(width: AppDimens.space8),
          AppIcon(AppIcons.chevronDown, color: context.palette.inkSecondary),
        ],
      ),
    ),
  );
}

class _DropdownChoices extends StatefulWidget {
  const _DropdownChoices({
    required this.label,
    required this.value,
    required this.options,
    this.optionLabel,
  });
  final String label;
  final String value;
  final List<String> options;
  final String Function(String)? optionLabel;
  @override
  State<_DropdownChoices> createState() => _DropdownChoicesState();
}

class _DropdownChoicesState extends State<_DropdownChoices> {
  late List<String> _shown = widget.options;
  Timer? _timer;
  // La recherche concerne uniquement la présentation des choix disponibles.
  String _normalize(String value) {
    const accents = {
      'é': 'e',
      'è': 'e',
      'ê': 'e',
      'ë': 'e',
      'à': 'a',
      'â': 'a',
      'ä': 'a',
      'î': 'i',
      'ï': 'i',
      'ô': 'o',
      'ö': 'o',
      'ù': 'u',
      'û': 'u',
      'ü': 'u',
      'ç': 'c',
    };
    return value.toLowerCase().split('').map((c) => accents[c] ?? c).join();
  }

  void _search(String value) {
    _timer?.cancel();
    _timer = Timer(searchDebounce, () {
      if (!mounted) return;
      final query = _normalize(value.trim());
      setState(
        () => _shown = widget.options
            .where(
              (option) => _normalize(
                '$option ${widget.optionLabel?.call(option) ?? ''}',
              ).contains(query),
            )
            .toList(),
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppSheet(
    children: [
      Text('Choisir : ${widget.label}', style: context.text.titleLarge),
      AppInput(
        placeholder: 'Rechercher',
        leadingIcon: AppIcons.search,
        onChanged: _search,
        textInputAction: TextInputAction.search,
      ),
      SizedBox(
        height:
            MediaQuery.sizeOf(context).height *
            AppDimens.countryListHeightRatio,
        child: _shown.isEmpty
            ? Center(
                child: Text('Aucun résultat', style: context.text.subtitle),
              )
            : ListView.builder(
                itemCount: _shown.length,
                itemBuilder: (_, index) => ListRow(
                  title:
                      widget.optionLabel?.call(_shown[index]) ?? _shown[index],
                  highlighted: widget.value == _shown[index],
                  onTap: () => Navigator.of(context).pop(_shown[index]),
                ),
              ),
      ),
    ],
  );
}
