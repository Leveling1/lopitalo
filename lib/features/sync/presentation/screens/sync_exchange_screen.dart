import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/sync_bloc.dart';
import '../../domain/repositories/local_sync_repository.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/feedback/app_loading.dart';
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
class SyncExchangeScreen extends StatefulWidget {
  const SyncExchangeScreen({super.key});

  @override
  State<SyncExchangeScreen> createState() => _SyncExchangeScreenState();
}

class _SyncExchangeScreenState extends State<SyncExchangeScreen> {
  @override
  void initState() {
    super.initState();
    context.read<SyncBloc>().add(
      const LocalSyncRequested(LocalSyncAction.exchange),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final p = context.palette;
    return BlocBuilder<SyncBloc, SyncState>(
      builder: (context, state) => SyncBuilder(
        builder: (context, data) => AppPage(
          topBar: AppTopBar(
            title: state.busy ? 'Échange en cours' : 'Échange local',
            leading: TopBarLeading.back,
            subtitle: 'avec ${data.partner}',
          ),
          footer: FormFooter(
            children: [
              AppButton(
                label: state.busy ? 'Arrêter' : 'Fermer',
                style: AppButtonStyle.secondary,
                expand: true,
                onPressed: () {
                  context.read<SyncBloc>().add(
                    const LocalSyncRequested(LocalSyncAction.stop),
                  );
                  context.pop();
                },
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
                if (state.busy) const AppLoading(),
                Text('Dernier échange terminé', style: t.subtitle),
                const SizedBox(height: AppDimens.space8),
                _Progress(label: 'Envoi', done: data.sent, total: data.toSend),
                const SizedBox(height: AppDimens.space20),
                _Progress(
                  label: 'Réception',
                  done: data.received,
                  total: data.toReceive,
                ),
                const SizedBox(height: AppDimens.space8),
                if (data.conflicts.isNotEmpty)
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
                        Expanded(
                          child: Text(
                            '${data.conflicts.length} champs à revoir',
                            style: t.caption,
                          ),
                        ),
                      ],
                    ),
                  ),
                Text(
                  state.message.isEmpty ? data.receivedDetail : state.message,
                  style: t.subtitle,
                ),
                if (!state.busy)
                  AppButton(
                    label: 'Réessayer',
                    onPressed: () => context.read<SyncBloc>().add(
                      const LocalSyncRequested(LocalSyncAction.exchange),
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
