import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/buttons/link_prompt.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/core/widgets/forms/segmented_control.dart';
import 'package:lopitalo/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:lopitalo/features/auth/presentation/widgets/login_staff_step.dart';

/// Envoi du formulaire ; [establishmentCode] absent pour le créateur.
typedef LoginSubmit =
    void Function(
      String identifier,
      String password,
      String? establishmentCode,
    );

/// Formulaire de connexion.
///
/// Personnel : code de l'établissement, puis nom complet et mot de passe.
/// Créateur de l'établissement : adresse e-mail et mot de passe.
class LoginForm extends StatefulWidget {
  const LoginForm({
    super.key,
    required this.establishmentCode,
    required this.initialIdentifier,
    required this.ownerDevice,
    required this.onSubmit,
    required this.onInvite,
    this.title,
    this.gap = AppDimens.formGap,
    this.centerNote = true,
    this.footer,
  });

  /// Code de l'établissement de ce téléphone (vide s'il n'est pas rattaché).
  final String establishmentCode;
  final String initialIdentifier;

  /// Ce téléphone est celui du créateur de l'établissement.
  final bool ownerDevice;
  final LoginSubmit onSubmit;

  /// Première connexion : code d'invitation.
  final VoidCallback onInvite;

  /// Titre « Connexion » (style selon l'écran).
  final Widget? title;
  final double gap;
  final bool centerNote;
  final Widget? footer;

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  // Saisie (état visuel), gardée quand on change de profil.
  late bool _owner = widget.ownerDevice;
  late String _code = widget.ownerDevice ? '' : widget.establishmentCode;
  late String _email = widget.ownerDevice ? widget.initialIdentifier : '';
  late String _name = widget.ownerDevice ? '' : widget.initialIdentifier;
  String _password = '';

  void _submit() => _owner
      ? widget.onSubmit(_email, _password, null)
      : widget.onSubmit(_name, _password, _code);

  @override
  Widget build(BuildContext context) => BlocSelector<AuthBloc, AuthState, bool>(
    selector: (s) => s.loginEstablishment != null,
    builder: (context, found) {
      final t = context.text;
      final align = widget.centerNote ? TextAlign.center : TextAlign.start;
      final children = <Widget>[
        ?widget.title,
        SegmentedControl(
          labels: const ['Personnel', 'Créateur'],
          selected: _owner ? 1 : 0,
          onChanged: (i) => setState(() => _owner = i == 1),
        ),
        if (_owner)
          AppField(
            key: const ValueKey('email'),
            label: 'Adresse e-mail',
            hint: "Pour la personne qui a inscrit l'établissement.",
            child: AppInput(
              initialValue: _email,
              keyboardType: TextInputType.emailAddress,
              onChanged: (v) => _email = v,
            ),
          )
        else ...[
          LoginStaffStep(initialCode: _code, onChanged: (v) => _code = v),
          if (found)
            AppField(
              key: const ValueKey('name'),
              label: 'Identifiant',
              hint: 'Nom, postnom et prénom, séparés par un espace.',
              child: AppInput(
                initialValue: _name,
                placeholder: 'NOM POSTNOM PRÉNOM',
                onChanged: (v) => _name = v,
              ),
            ),
        ],
        if (_owner || found) ...[
          _Password(onChanged: (v) => _password = v),
          BlocSelector<AuthBloc, AuthState, bool>(
            selector: (state) => state.signInStatus == LoadStatus.loading,
            builder: (context, busy) => AppButton(
              label: 'Se connecter',
              isLoading: busy,
              expand: true,
              onPressed: busy ? null : _submit,
            ),
          ),
        ],
        if (!_owner) ...[
          if (found)
            Text(
              'Mot de passe oublié ? Un administrateur de votre '
              'établissement peut le réinitialiser.',
              style: t.subtitle,
              textAlign: align,
            ),
          LinkPrompt(
            question: 'Première connexion ?',
            label: "Utiliser mon code d'invitation",
            onPressed: widget.onInvite,
          ),
        ],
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
    },
  );
}

class _Password extends StatelessWidget {
  const _Password({required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) =>
      BlocSelector<AuthBloc, AuthState, String?>(
        selector: (s) => s.errorText,
        builder: (context, error) => AppField(
          label: 'Mot de passe',
          hint: error,
          error: error != null,
          child: AppInput(
            obscure: true,
            onChanged: onChanged,
            textInputAction: TextInputAction.done,
          ),
        ),
      );
}
