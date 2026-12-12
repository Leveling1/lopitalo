import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/data/establishment_banner.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';

/// Formulaire de connexion : établissement, identifiant, mot de passe.
class LoginForm extends StatefulWidget {
  const LoginForm({
    super.key,
    required this.establishmentName,
    required this.initialIdentifier,
    required this.onSubmit,
    required this.onChangeEstablishment,
    this.title,
    this.gap = AppDimens.formGap,
    this.centerNote = true,
    this.footer,
  });

  final String establishmentName;
  final String initialIdentifier;
  final ValueChanged<String> onSubmit;
  final VoidCallback onChangeEstablishment;

  /// Titre « Connexion » (style selon l'écran).
  final Widget? title;
  final double gap;
  final bool centerNote;
  final Widget? footer;

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  late String _identifier = widget.initialIdentifier;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final children = <Widget>[
      ?widget.title,
      EstablishmentBanner(
        name: widget.establishmentName,
        detail: 'Établissement',
        actionLabel: 'Changer',
        onTap: widget.onChangeEstablishment,
      ),
      AppField(
        label: 'Identifiant',
        child: AppInput(
          initialValue: widget.initialIdentifier,
          mono: true,
          onChanged: (v) => _identifier = v,
        ),
      ),
      const AppField(
        label: 'Mot de passe',
        child: AppInput(initialValue: '••••••••••', obscure: true),
      ),
      AppButton(
        label: 'Se connecter',
        expand: true,
        onPressed: () => widget.onSubmit(_identifier),
      ),
      Text(
        'Mot de passe oublié ? Un administrateur de votre établissement peut '
        'le réinitialiser.',
        style: t.subtitle,
        textAlign: widget.centerNote ? TextAlign.center : TextAlign.start,
      ),
      ?widget.footer,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) SizedBox(height: widget.gap),
          children[i],
        ],
      ],
    );
  }
}
