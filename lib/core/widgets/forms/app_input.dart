import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../animations/app_motion.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../icons/app_icon.dart';
import '../../animations/press/pressable.dart';

/// Apparence d'un champ de saisie.
enum AppInputLook {
  /// Saisie normale ; contour bleu lien quand on écrit.
  normal,

  /// Valeur hors norme : contour rouge.
  error,

  /// Valeur fixe, non modifiable : fond bleu très clair, sans contour.
  readOnly,
}

/// Taille du texte d'un champ.
enum AppInputSize {
  /// Texte courant (17).
  regular,

  /// Constante vitale (gros chiffres de 24).
  vital,

  /// Résultat de laboratoire (chiffres de 22).
  result,
}

/// Champ de saisie aux coins squircle : texte, chiffres, mot de passe.
class AppInput extends StatefulWidget {
  const AppInput({
    super.key,
    this.initialValue,
    this.placeholder,
    this.look = AppInputLook.normal,
    this.size = AppInputSize.regular,
    this.mono = false,
    this.obscure = false,
    this.showObscureToggle = true,
    this.leadingIcon,
    this.trailingIcon,
    this.unit,
    this.keyboardType,
    this.multiline = false,
    this.onTap,
    this.onChanged,
    this.semanticLabel,
    this.autofocus = false,
    this.textInputAction,
  });

  final String? initialValue;

  /// Texte gris affiché quand le champ est vide.
  final String? placeholder;
  final AppInputLook look;
  final AppInputSize size;

  /// Chiffres à chasse fixe (identifiant, n° de dossier, téléphone).
  final bool obscure;

  /// Œil pour afficher le mot de passe.
  final bool showObscureToggle;
  final bool mono;
  final AppIcons? leadingIcon;

  /// Icône à droite (chevron d'une liste de choix).
  final AppIcons? trailingIcon;

  /// Unité affichée à droite (°C, /min, g/dl…).
  final String? unit;
  final TextInputType? keyboardType;
  final bool multiline;

  /// Champ de choix : ouvre une liste au lieu du clavier.
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;
  final String? semanticLabel;

  /// Clavier ouvert dès l'affichage (recherche).
  final bool autofocus;

  /// Touche d'action du clavier. Par défaut « Suivant » sur une ligne :
  /// elle passe au champ suivant, ou ferme le clavier au dernier champ.
  final TextInputAction? textInputAction;

  @override
  State<AppInput> createState() => _AppInputState();
}

class _AppInputState extends State<AppInput> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialValue,
  );
  final FocusNode _focus = FocusNode();
  bool _hidden = true;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  /// « Suivant » du clavier : champ suivant, ou clavier fermé au dernier.
  void _next() {
    final policy =
        FocusTraversalGroup.maybeOf(context) ?? ReadingOrderTraversalPolicy();
    final last = policy.findLastFocus(_focus, ignoreCurrentFocus: true);
    if (identical(last, _focus)) {
      _focus.unfocus();
    } else {
      _focus.nextFocus();
    }
  }

  /// Ouvre le champ depuis ses marges ; rouvre le clavier s'il a été fermé.
  void _open() {
    if (_focus.hasFocus) {
      SystemChannels.textInput.invokeMethod<void>('TextInput.show');
    } else {
      _focus.requestFocus();
    }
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
    final focused = _focus.hasFocus;
    final (border, width) = switch (widget.look) {
      AppInputLook.error => (p.urgent, AppDimens.borderStrong),
      AppInputLook.readOnly => (null, AppDimens.border),
      AppInputLook.normal =>
        focused ? (p.link, AppDimens.borderFocus) : (p.line, AppDimens.border),
    };
    final style = switch (widget.size) {
      AppInputSize.regular => widget.mono ? t.mono : t.input,
      AppInputSize.vital => t.vitalInput,
      AppInputSize.result => t.resultInput,
    };
    final minHeight = switch (widget.size) {
      AppInputSize.regular =>
        widget.multiline ? AppDimens.textAreaMinHeight : AppDimens.inputHeight,
      AppInputSize.vital => AppDimens.inputHeightLarge,
      AppInputSize.result => AppDimens.inputHeightResult,
    };
    final readOnly =
        widget.look == AppInputLook.readOnly || widget.onTap != null;
    // Un champ de choix ou figé n'est pas une étape du « Suivant ».
    _focus.skipTraversal = readOnly;
    final action =
        widget.textInputAction ??
        (widget.multiline ? TextInputAction.newline : TextInputAction.next);
    // L'œil du mot de passe et les marges font partie du champ : les toucher
    // ne ferme pas le clavier.
    return TextFieldTapRegion(
      // Toute la case ouvre le champ, pas seulement la ligne de texte.
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: widget.onTap ?? (readOnly ? null : _open),
        child: AnimatedContainer(
          duration: AppMotion.standard,
          constraints: BoxConstraints(minHeight: minHeight),
          padding: EdgeInsets.symmetric(
            horizontal: AppDimens.inputPaddingH,
            vertical: widget.multiline ? AppDimens.space14 : AppDimens.space0,
          ),
          decoration: AppShapes.box(
            color: widget.look == AppInputLook.readOnly
                ? p.surfaceTint
                : p.surface,
            borderColor: border,
            borderWidth: width,
          ),
          child: Row(
            crossAxisAlignment: widget.multiline
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: [
              if (widget.leadingIcon != null) ...[
                AppIcon(widget.leadingIcon!, color: p.ink),
                const SizedBox(width: AppDimens.space8),
              ],
              Expanded(
                child: TextField(
                  controller: _controller,
                  focusNode: _focus,
                  autofocus: widget.autofocus,
                  textInputAction: action,
                  onEditingComplete: action == TextInputAction.next
                      ? _next
                      : null,
                  // Toucher en dehors du champ ferme le clavier.
                  onTapOutside: (_) => _focus.unfocus(),
                  readOnly: readOnly,
                  onTap: widget.onTap,
                  onChanged: widget.onChanged,
                  obscureText: widget.obscure && _hidden,
                  obscuringCharacter: '•',
                  keyboardType: widget.keyboardType,
                  enableSuggestions: !widget.obscure,
                  autocorrect: !widget.obscure,
                  maxLines: widget.multiline ? null : 1,
                  style: style,
                  cursorColor: p.link,
                  inputFormatters: widget.multiline
                      ? null
                      : [FilteringTextInputFormatter.singleLineFormatter],
                  decoration: InputDecoration(
                    isCollapsed: true,
                    border: InputBorder.none,
                    hintText: widget.placeholder,
                    hintStyle: t.input.copyWith(color: p.inkSecondary),
                    semanticCounterText: widget.semanticLabel,
                  ),
                ),
              ),
              if (widget.unit != null) ...[
                const SizedBox(width: AppDimens.space8),
                Text(widget.unit!, style: t.subtitle),
              ],
              if (widget.obscure && widget.showObscureToggle)
                Pressable(
                  semanticLabel: _hidden
                      ? 'Afficher le mot de passe'
                      : 'Masquer le mot de passe',
                  onTap: () => setState(() => _hidden = !_hidden),
                  builder: (context, _) => Padding(
                    padding: const EdgeInsets.all(AppDimens.space12),
                    child: AppIcon(
                      _hidden ? AppIcons.eye : AppIcons.eyeOff,
                      color: p.ink,
                    ),
                  ),
                ),
              if (widget.trailingIcon != null) ...[
                const SizedBox(width: AppDimens.space8),
                AppIcon(widget.trailingIcon!, color: p.inkSecondary),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
