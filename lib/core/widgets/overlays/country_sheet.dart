import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phone_input/phone_input_package.dart';

import '../../bloc/debounce.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../data/list_row.dart';
import '../forms/app_input.dart';
import '../forms/countries.dart';
import '../forms/country_flag.dart';
import '../icons/app_icon.dart';
import 'app_sheet.dart';

/// Feuille « Pays » du champ téléphone : recherche par nom ou indicatif, puis
/// liste des pays. Le pays choisi est en tête et surligné.
class CountrySheet extends StatefulWidget {
  const CountrySheet({super.key, required this.selected});

  final IsoCode selected;

  /// Ouvre la feuille ; renvoie le pays choisi, ou null si elle est fermée.
  static Future<IsoCode?> show(
    BuildContext context, {
    required IsoCode selected,
  }) => showAppSheet<IsoCode>(
    context: context,
    builder: (_) => CountrySheet(selected: selected),
  );

  @override
  State<CountrySheet> createState() => _CountrySheetState();
}

class _CountrySheetState extends State<CountrySheet> {
  late List<Country> _shown = Countries.search('', selected: widget.selected);
  Timer? _debounce;

  void _search(String query) {
    _debounce?.cancel();
    _debounce = Timer(searchDebounce, () {
      if (!mounted) return;
      setState(
        () => _shown = Countries.search(query, selected: widget.selected),
      );
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return AppSheet(
      children: [
        Text('Pays', style: t.titleLarge),
        AppInput(
          placeholder: 'Pays ou indicatif',
          leadingIcon: AppIcons.search,
          textInputAction: TextInputAction.search,
          onChanged: _search,
        ),
        SizedBox(
          height:
              MediaQuery.sizeOf(context).height *
              AppDimens.countryListHeightRatio,
          child: _shown.isEmpty
              ? Center(child: Text('Aucun pays trouvé', style: t.subtitle))
              : ListView.builder(
                  itemCount: _shown.length,
                  itemBuilder: (context, i) => _CountryRow(
                    country: _shown[i],
                    selected: _shown[i].isoCode == widget.selected,
                  ),
                ),
        ),
      ],
    );
  }
}

class _CountryRow extends StatelessWidget {
  const _CountryRow({required this.country, required this.selected});

  final Country country;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return ListRow(
      leading: CountryFlag(country.isoCode, size: AppDimens.countryFlag),
      title: country.name,
      titleStyle: selected ? t.item : t.bodyInk,
      trailing: Text('+${country.countryCode}', style: t.monoSmall),
      highlighted: selected,
      onTap: () => Navigator.of(context).pop(country.isoCode),
    );
  }
}
