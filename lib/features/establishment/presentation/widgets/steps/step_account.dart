import 'package:flutter_bloc/flutter_bloc.dart';
import '../registration_field.dart';
import '../../bloc/establishment_bloc.dart';
import '../../../domain/usecases/edit_registration.dart';
import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';

/// Étape 6 : le compte du premier administrateur.
class StepAccount extends StatefulWidget {
  const StepAccount({super.key, required this.data});

  final RegistrationDraft data;

  @override
  State<StepAccount> createState() => _StepAccountState();
}

class _StepAccountState extends State<StepAccount> {
  @override
  void initState() {
    super.initState();
    // Le champ visuel remonte vide ; son ancienne saisie ne doit pas rester active.
    context.read<EstablishmentBloc>().add(
      const RegistrationPasswordChanged(''),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final admin = widget.data.admin;
    return FormStack(
      children: [
        TwoColumns(
          left: RegistrationFieldView(
            field: 'lastName',
            label: 'Nom',
            builder: (error) => AppInput(
              look: error ? AppInputLook.error : AppInputLook.normal,
              onChanged: (v) => context.read<EstablishmentBloc>().add(
                RegistrationEdited(RegistrationField.lastName, v),
              ),
              initialValue: admin.lastName,
            ),
          ),
          right: RegistrationFieldView(
            field: 'firstName',
            label: 'Prénom',
            builder: (error) => AppInput(
              look: error ? AppInputLook.error : AppInputLook.normal,
              onChanged: (v) => context.read<EstablishmentBloc>().add(
                RegistrationEdited(RegistrationField.firstName, v),
              ),
              initialValue: admin.firstName,
            ),
          ),
        ),
        RegistrationFieldView(
          field: 'function',
          label: 'Fonction',
          builder: (error) => AppInput(
            look: error ? AppInputLook.error : AppInputLook.normal,
            onChanged: (v) => context.read<EstablishmentBloc>().add(
              RegistrationEdited(RegistrationField.function, v),
            ),
            initialValue: admin.function,
          ),
        ),
        RegistrationFieldView(
          field: 'email',
          label: 'Adresse e-mail',
          required: true,
          hint: 'Sert à vous connecter et à récupérer le compte.',
          builder: (error) => AppInput(
            look: error ? AppInputLook.error : AppInputLook.normal,
            onChanged: (v) => context.read<EstablishmentBloc>().add(
              RegistrationEdited(RegistrationField.email, v),
            ),
            initialValue: admin.email,
            leadingIcon: AppIcons.mail,
          ),
        ),
        RegistrationFieldView(
          field: 'password',
          label: 'Mot de passe',
          required: true,
          builder: (error) => AppInput(
            look: error ? AppInputLook.error : AppInputLook.normal,
            obscure: true,
            onChanged: (v) => context.read<EstablishmentBloc>().add(
              RegistrationPasswordChanged(v),
            ),
          ),
        ),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '* ',
                style: t.captionBold.copyWith(color: context.palette.urgent),
              ),
              const TextSpan(text: 'champ obligatoire'),
            ],
          ),
          style: t.caption,
        ),
      ],
    );
  }
}
