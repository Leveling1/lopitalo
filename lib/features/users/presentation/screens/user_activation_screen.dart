import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/layout/form_footer.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';
import 'package:lopitalo/core/widgets/surfaces/qr_card.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';
import 'package:lopitalo/features/users/presentation/bloc/users_bloc.dart';

/// Code d'activation à montrer en personne ou à envoyer. Il n'est affiché
/// qu'ici, une seule fois : la base n'en garde que l'empreinte.
class UserActivationScreen extends StatelessWidget {
  const UserActivationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return BlocSelector<UsersBloc, UsersState, IssuedCode?>(
      selector: (s) => s.issued,
      builder: (context, issued) {
        if (issued == null) return const AppPage(body: SizedBox.shrink());
        final (first, second) = issued.halves;
        return AppPage(
          topBar: AppTopBar(
            title: "Code d'activation",
            subtitle: issued.name,
            leading: TopBarLeading.close,
          ),
          footer: FormFooter(
            children: [_ShareButton(message: issued.shareMessage)],
          ),
          body: CenteredContent(
            child: ListView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimens.space16,
                vertical: AppDimens.space20,
              ),
              children: [
                QrCard(
                  data: issued.qrPayload,
                  children: [
                    Semantics(
                      label: "Code d'activation $first $second",
                      excludeSemantics: true,
                      child: Text('$first · $second', style: t.activationCode),
                    ),
                    Text(
                      '${issued.firstName} tape ces 6 caractères dans « Rejoindre '
                      'un établissement », puis « Code d\'invitation ». '
                      'Identifiant : ${issued.loginIdentifier}.',
                      textAlign: TextAlign.center,
                      style: t.subtitle,
                    ),
                  ],
                ),
                const SizedBox(height: AppDimens.space16),
                Text(
                  issued.published
                      ? 'Invitation disponible en ligne. Le nouveau téléphone doit être connecté à Internet pour la première activation.'
                      : issued.publicationError ??
                            'Invitation locale : rattachez d’abord le téléphone avec le QR d’enrôlement dans Synchronisation.',
                  style: t.subtitle,
                ),
                if (!issued.published) ...[
                  const SizedBox(height: AppDimens.space12),
                  BlocBuilder<UsersBloc, UsersState>(
                    buildWhen: (a, b) => a.actionStatus != b.actionStatus,
                    builder: (context, state) => AppButton(
                      label: 'Publier l’invitation en ligne',
                      onPressed: state.actionStatus == LoadStatus.loading
                          ? null
                          : () => context.read<UsersBloc>().add(
                              const UsersInvitationPublished(),
                            ),
                    ),
                  ),
                ],
                const SizedBox(height: AppDimens.space16),
                AppCard(
                  child: Row(
                    children: [
                      AppIcon(AppIcons.clock, color: context.palette.ink),
                      const SizedBox(width: AppDimens.space12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(issued.validity, style: t.item),
                            Text(issued.validityDetail, style: t.subtitle),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Ouvre la fenêtre de partage du téléphone : WhatsApp, e-mail, SMS…
class _ShareButton extends StatelessWidget {
  const _ShareButton({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => AppButton(
    label: 'Partager l’invitation',
    icon: AppIcons.share,
    style: AppButtonStyle.secondary,
    onPressed: () {
      // Sur tablette iOS, la fenêtre s'ancre sur le bouton.
      final box = context.findRenderObject() as RenderBox?;
      SharePlus.instance.share(
        ShareParams(
          text: message,
          subject: 'Invitation Lopitalo',
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    },
  );
}
