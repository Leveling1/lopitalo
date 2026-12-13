import 'package:flutter/material.dart';
import 'package:phone_input/phone_input_package.dart';

import '../../animations/app_motion.dart';
import '../../animations/press/pressable.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../icons/app_icon.dart';
import '../overlays/country_sheet.dart';
import 'app_input.dart';
import 'countries.dart';
import 'country_flag.dart';

export 'package:phone_input/phone_input_package.dart' show IsoCode, PhoneNumber;

/// Champ de numéro de téléphone (`PhoneInput` du package phone_input), au
/// style d'[AppInput] : même hauteur, coins squircle, contour bleu lien quand
/// on écrit.
///
/// À gauche, le drapeau du pays : un appui ouvre la feuille « Pays »
/// ([CountrySheet]). Le numéro est mis en forme et limité selon le pays ;
/// un numéro collé avec son indicatif (« +33… ») change le pays tout seul.
/// Pays par défaut : République démocratique du Congo (+243).
class AppPhoneInput extends StatefulWidget {
  const AppPhoneInput({
    super.key,
    this.initialValue,
    this.defaultCountry = IsoCode.CD,
    this.placeholder,
    this.look = AppInputLook.normal,
    this.onChanged,
  });

  /// Numéro au format international (« +243 81 000 0000 »).
  final String? initialValue;

  /// Pays affiché quand [initialValue] est vide.
  final IsoCode defaultCountry;

  /// Texte gris affiché quand le champ est vide.
  final String? placeholder;
  final AppInputLook look;

  /// Numéro saisi (null si le champ est vide).
  final ValueChanged<PhoneNumber?>? onChanged;

  @override
  State<AppPhoneInput> createState() => _AppPhoneInputState();
}

class _AppPhoneInputState extends State<AppPhoneInput> {
  late final PhoneController _controller = PhoneController(
    _parse(widget.initialValue),
  );
  final FocusNode _focus = FocusNode();
  late IsoCode _country = _controller.value?.isoCode ?? widget.defaultCountry;

  /// Lit un numéro international ; null s'il est vide ou illisible.
  static PhoneNumber? _parse(String? text) {
    if (text == null || text.trim().isEmpty) return null;
    try {
      return PhoneNumber.parse(text);
    } on Object {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
    _controller.addListener(_onPhoneChanged);
  }

  void _onPhoneChanged() {
    final phone = _controller.value;
    // Un numéro collé avec son indicatif change le pays.
    if (phone != null && phone.isoCode != _country) {
      setState(() => _country = phone.isoCode);
    }
    widget.onChanged?.call(phone);
  }

  Future<void> _chooseCountry() async {
    final country = await CountrySheet.show(context, selected: _country);
    if (country == null || !mounted) return;
    setState(() => _country = country);
    _controller.value = PhoneNumber(
      isoCode: country,
      nsn: _controller.value?.nsn ?? '',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    final (border, width) = switch (widget.look) {
      AppInputLook.error => (p.urgent, AppDimens.borderStrong),
      AppInputLook.readOnly => (null, AppDimens.border),
      AppInputLook.normal =>
        _focus.hasFocus
            ? (p.link, AppDimens.borderFocus)
            : (p.line, AppDimens.border),
    };
    // Bord « outline » invisible : le numéro est centré en hauteur
    // (avec un bord simple, InputDecorator le colle en haut).
    const none = OutlineInputBorder(borderSide: BorderSide.none);
    return AnimatedContainer(
      duration: AppMotion.standard,
      constraints: const BoxConstraints(minHeight: AppDimens.inputHeight),
      padding: const EdgeInsets.only(right: AppDimens.inputPaddingH),
      decoration: AppShapes.box(
        color: widget.look == AppInputLook.readOnly ? p.surfaceTint : p.surface,
        borderColor: border,
        borderWidth: width,
      ),
      // Toucher en dehors du champ ferme le clavier : sur iPhone, le clavier
      // du téléphone n'a pas de touche pour se fermer. Le drapeau fait
      // partie du champ : le toucher ne ferme pas le clavier.
      child: TextFieldTapRegion(
        onTapOutside: (_) => _focus.unfocus(),
        child: PhoneInput(
          controller: _controller,
          focusNode: _focus,
          // Le pays choisi reste affiché même si le numéro est effacé.
          defaultCountry: _country,
          enabled: widget.look != AppInputLook.readOnly,
          countrySelectorNavigator:
              const CountrySelectorNavigator.bottomSheet(),
          // Le pays se choisit avec le drapeau ; l'indicatif n'est qu'affiché.
          isCountrySelectionEnabled: false,
          showFlagInInput: false,
          showArrow: false,
          // La validité du numéro est décidée par le bloc, pas par le champ.
          validator: PhoneValidator.none,
          autovalidateMode: AutovalidateMode.disabled,
          autofillHints: const [AutofillHints.telephoneNumber],
          style: t.mono,
          textAlignVertical: TextAlignVertical.center,
          countryCodeStyle: t.mono.copyWith(color: p.inkSecondary),
          cursorColor: p.link,
          decoration: InputDecoration(
            isDense: true,
            filled: false,
            contentPadding: EdgeInsets.zero,
            border: none,
            enabledBorder: none,
            focusedBorder: none,
            disabledBorder: none,
            errorBorder: none,
            focusedErrorBorder: none,
            hintText: widget.placeholder,
            hintStyle: t.input.copyWith(color: p.inkSecondary),
            prefixIcon: _CountryButton(
              country: _country,
              onTap: widget.look == AppInputLook.readOnly
                  ? null
                  : _chooseCountry,
            ),
            prefixIconConstraints: const BoxConstraints(
              minHeight: AppDimens.inputHeight,
            ),
          ),
        ),
      ),
    );
  }
}

/// Drapeau et flèche du pays, séparés du numéro par un trait.
class _CountryButton extends StatelessWidget {
  const _CountryButton({required this.country, required this.onTap});

  final IsoCode country;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Pressable(
      onTap: onTap,
      semanticLabel:
          'Pays : ${Countries.name(country)} '
          '${Countries.dialCode(country)}. Changer de pays',
      builder: (context, _) => Padding(
        padding: const EdgeInsets.only(
          left: AppDimens.inputPaddingH,
          right: AppDimens.space8,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CountryFlag(country),
            const SizedBox(width: AppDimens.space4),
            AppIcon(
              AppIcons.chevronDown,
              size: AppDimens.iconSm,
              color: p.inkSecondary,
            ),
            const SizedBox(width: AppDimens.space8),
            Container(
              width: AppDimens.border,
              height: AppDimens.phoneDividerHeight,
              color: p.line,
            ),
          ],
        ),
      ),
    );
  }
}
