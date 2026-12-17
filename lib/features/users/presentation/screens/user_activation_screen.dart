import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/data/key_value_list.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/layout/form_footer.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';
import 'package:lopitalo/core/widgets/surfaces/qr_card.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';
import 'package:lopitalo/features/users/presentation/bloc/users_bloc.dart';
import '../widgets/invitation_publication_status.dart';

/// Code d'activation à montrer en personne ou à envoyer. Il n'est affiché
/// qu'ici, une seule fois : la base n'en garde que l'empreinte.
class UserActivationScreen extends StatelessWidget {
  const UserActivationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    void goBack() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.users);
      }
    }

    return BlocSelector<UsersBloc, UsersState, IssuedCode?>(
      selector: (s) => s.issued,
      builder: (context, issued) {
        if (issued == null) {
          return AppPage(
            refreshable: false,
            topBar: AppTopBar(
              title: "Code d'activation",
              leading: TopBarLeading.back,
              onLeading: goBack,
            ),
            body: CenteredContent(
              child: Padding(
                padding: const EdgeInsets.all(AppDimens.space16),
                child: Text(
                  'Ce code n’est plus disponible. Revenez à la fiche du personnel pour en créer un nouveau.',
                  style: t.bodyLarge,
                ),
              ),
            ),
          );
        }
        final (first, second) = issued.halves;
        return AppPage(
          topBar: AppTopBar(
            title: "Code d'activation",
            subtitle: issued.name,
            leading: TopBarLeading.back,
            onLeading: goBack,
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
                      '${issued.firstName} tape ces 6 caractères dans « Je '
                      'travaille dans un établissement ».',
                      textAlign: TextAlign.center,
                      style: t.subtitle,
                    ),
                  ],
                ),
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
                const SizedBox(height: AppDimens.space16),
                const InvitationPublicationStatus(),
                const SizedBox(height: AppDimens.space16),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Pour se connecter ensuite', style: t.item),
                      const SizedBox(height: AppDimens.space8),
                      KeyValueList(
                        items: [
                          KeyValue(
                            "Code de l'établissement",
                            issued.establishmentCode,
                            mono: true,
                          ),
                          KeyValue('Identifiant', issued.loginIdentifier),
                          const KeyValue(
                            'Mot de passe',
                            'Choisi à l’activation',
                          ),
                        ],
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
