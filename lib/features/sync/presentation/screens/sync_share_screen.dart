import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:flutter/material.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';
import '../widgets/live_qr.dart';
import 'package:lopitalo/features/sync/presentation/widgets/sync_builder.dart';

/// Partager ses données : un QR code à faire scanner par un collègue.
class SyncShareScreen extends StatelessWidget {
  const SyncShareScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return SyncBuilder(
      builder: (context, data) => AppPage(
        topBar: const AppTopBar(
          title: 'Partager mes données',
          leading: TopBarLeading.close,
        ),
        body: CenteredContent(
          child: ListView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimens.space16,
              vertical: AppDimens.space20,
            ),
            children: [
              const AppCard(child: LiveQr(size: AppDimens.qrSizeLarge)),
              const SizedBox(height: AppDimens.space16),
              AppButton(
                label: 'Scanner un code',
                onPressed: () => context.push(AppRoutes.syncScan),
              ),
              AppCard(
                child: Row(
                  children: [
                    AppIcon(AppIcons.lock, color: context.palette.ink),
                    const SizedBox(width: AppDimens.space12),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            const TextSpan(text: 'Seuls les appareils de '),
                            TextSpan(
                              text: data.establishment,
                              style: t.subtitleStrong,
                            ),
                            const TextSpan(text: ' peuvent lire ce code.'),
                          ],
                        ),
                        style: t.subtitleInk,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
