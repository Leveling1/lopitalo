import 'package:flutter/services.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/data/establishment_banner.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/features/auth/presentation/bloc/auth_bloc.dart';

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

  /// Identifiant et mot de passe saisis.
  final void Function(String identifier, String password) onSubmit;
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
  String _password = '';

  void _submit() => widget.onSubmit(_identifier, _password);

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
        label: 'Téléphone ou nom d’utilisateur',
        hint: 'Propriétaire : votre adresse e-mail.',
        child: AppInput(
          initialValue: widget.initialIdentifier,
          mono: true,
          onChanged: (v) => _identifier = v,
        ),
      ),
      BlocSelector<AuthBloc, AuthState, String?>(
        selector: (s) => s.errorText,
        builder: (context, error) => AppField(
          label: 'Mot de passe',
          hint: error,
          error: error != null,
          child: AppInput(
            obscure: true,
            onChanged: (v) => _password = v,
            textInputAction: TextInputAction.done,
          ),
        ),
      ),
      BlocSelector<AuthBloc, AuthState, bool>(
        selector: (state) => state.signInStatus == LoadStatus.loading,
        builder: (context, busy) => AppButton(
          label: busy ? 'Connexion en cours…' : 'Se connecter',
          expand: true,
          onPressed: busy ? null : _submit,
        ),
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
