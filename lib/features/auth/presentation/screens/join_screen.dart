import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/data/option_card.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';

/// Rejoindre son établissement : trois façons de récupérer son compte.
class JoinScreen extends StatelessWidget {
  const JoinScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final p = context.palette;
    return AppPage(
      topBar: const AppTopBar(
        title: 'Rejoindre mon établissement',
        leading: TopBarLeading.back,
      ),
      body: CenteredContent(
        child: ListView(
          padding: const EdgeInsets.only(bottom: AppDimens.space24),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimens.space16,
                AppDimens.space20,
                AppDimens.space16,
                AppDimens.space4,
              ),
              child: Text(
                'Un administrateur de votre établissement a créé votre '
                'compte. Récupérez-le :',
                style: t.bodyLarge,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimens.space16,
                AppDimens.space12,
                AppDimens.space16,
                AppDimens.space0,
              ),
              child: Column(
                children: [
                  OptionCard(
                    icon: AppIcons.qrCode,
                    title: 'Scanner son QR code',
                    subtitle:
                        'Invitation en ligne ou enrôlement sur le même Wi-Fi',
                    recommended: true,
                    onTap: () => context.push(AppRoutes.syncScan),
                  ),
                  const SizedBox(height: AppDimens.listGap),
                  OptionCard(
                    icon: AppIcons.key,
                    title: "Saisir un code d'invitation",
                    subtitle: "6 caractères, donnés par l'administrateur",
                    onTap: () => context.push(AppRoutes.invite),
                  ),
                  const SizedBox(height: AppDimens.listGap),
                  OptionCard(
                    icon: AppIcons.wifi,
                    title: 'Chercher à proximité',
                    subtitle: "Téléphone de l'administrateur sur le même Wi-Fi",
                    onTap: () => context.push(AppRoutes.syncExchange),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimens.space16,
                AppDimens.space20,
                AppDimens.space16,
                AppDimens.space0,
              ),
              child: AppCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppIcon(AppIcons.info, color: p.ink),
                    const SizedBox(width: AppDimens.space12),
                    Expanded(
                      child: Text(
                        'Pas encore de compte ? Demandez à un administrateur '
                        'de votre service de vous en créer un.',
                        style: t.subtitle.copyWith(color: p.ink),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
