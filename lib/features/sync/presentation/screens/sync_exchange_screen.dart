import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/data/app_progress_bar.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/layout/form_footer.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';
import 'package:lopitalo/features/sync/presentation/widgets/sync_builder.dart';
import 'package:lopitalo/core/animations/press/pressable.dart';

/// Échange en cours : la seule barre de progression de l'application.
class SyncExchangeScreen extends StatelessWidget {
  const SyncExchangeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final p = context.palette;
    return SyncBuilder(
      builder: (context, data) => AppPage(
        topBar: AppTopBar(
          title: 'Échange en cours',
          subtitle: 'avec ${data.partner}',
        ),
        footer: FormFooter(
          children: [
            AppButton(
              label: 'Arrêter',
              style: AppButtonStyle.secondary,
              expand: true,
              onPressed: () => context.pop(),
            ),
          ],
        ),
        body: CenteredContent(
          child: ListView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimens.space16,
              vertical: AppDimens.space24,
            ),
            children: [
              _Progress(label: 'Envoi', done: data.sent, total: data.toSend),
              const SizedBox(height: AppDimens.space20),
              _Progress(
                label: 'Réception',
                done: data.received,
                total: data.toReceive,
              ),
              const SizedBox(height: AppDimens.space8),
              // Démo : ouvre le choix entre deux versions reçues.
              Pressable(
                onTap: () => context.push(AppRoutes.syncConflict),
                builder: (context, _) => Row(
                  children: [
                    AppIcon(
                      AppIcons.checkCircle,
                      size: AppDimens.iconSm,
                      color: p.inkSecondary,
                    ),
                    const SizedBox(width: AppDimens.space4),
                    Text(data.receivedDetail, style: t.caption),
                  ],
                ),
              ),
              const SizedBox(height: AppDimens.space20),
              AppCard(
                child: Text(
                  'Gardez les deux téléphones proches. Vous pouvez continuer '
                  "à travailler pendant l'échange.",
                  style: t.subtitleInk,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({
    required this.label,
    required this.done,
    required this.total,
  });

  final String label;
  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return Semantics(
      label: '$label : $done sur $total',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: t.item)),
              Text('$done sur $total', style: t.mono),
            ],
          ),
          const SizedBox(height: AppDimens.space10),
          AppProgressBar(value: total == 0 ? 0 : done / total),
        ],
      ),
    );
  }
}
