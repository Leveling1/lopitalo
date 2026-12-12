import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';

/// Étape 6 : le compte du premier administrateur.
class StepAccount extends StatelessWidget {
  const StepAccount({super.key, required this.data});

  final RegistrationDraft data;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final admin = data.admin;
    return FormStack(
      children: [
        TwoColumns(
          left: AppField(
            label: 'Nom',
            child: AppInput(initialValue: admin.lastName),
          ),
          right: AppField(
            label: 'Prénom',
            child: AppInput(initialValue: admin.firstName),
          ),
        ),
        AppField(
          label: 'Fonction',
          child: AppInput(initialValue: admin.function),
        ),
        AppField(
          label: 'Adresse e-mail',
          required: true,
          hint: 'Sert à vous connecter et à récupérer le compte.',
          child: AppInput(
            initialValue: admin.email,
            leadingIcon: AppIcons.mail,
          ),
        ),
        const AppField(
          label: 'Mot de passe',
          required: true,
          child: AppInput(initialValue: '••••••••••', obscure: true),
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
