import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../session/session.dart';
import '../../session/session_cubit.dart';
import '../buttons/app_icon_button.dart';
import '../data/app_avatar.dart';
import '../icons/app_icon.dart';
import '../overlays/account_sheet.dart';

/// Initiales de la personne connectée, dans la barre du haut : ouvre la
/// feuille « Compte ».
class AccountButton extends StatelessWidget {
  const AccountButton({super.key});

  @override
  Widget build(BuildContext context) {
    final initials = context.select<SessionCubit, String?>(
      (c) => c.state?.initials,
    );
    return AppIconButton(
      icon: AppIcons.user,
      label: 'Mon compte',
      onPressed: () => AccountSheet.show(context),
      child: initials == null
          ? null
          : AppAvatar(initials: initials, size: AppAvatarSize.small),
    );
  }
}

/// Raccourci pour lire la session ouverte dans un écran.
extension SessionRead on BuildContext {
  Session? get session => select<SessionCubit, Session?>((c) => c.state);
}
