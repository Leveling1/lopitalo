import 'package:lopitalo/core/clinical/counted.dart';
import 'package:lopitalo/core/widgets/layout/app_data_refresh.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/sync_bloc.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_layout.dart';
import 'package:lopitalo/core/widgets/layout/form_footer.dart';
import 'package:lopitalo/core/widgets/layout/pane.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/navigation/main_top_bar.dart';
import 'package:lopitalo/features/sync/domain/entities/sync_data.dart';
import 'package:lopitalo/features/sync/presentation/widgets/qr_share.dart';
import 'package:lopitalo/features/sync/presentation/widgets/sync_builder.dart';
import 'package:lopitalo/features/sync/presentation/widgets/sync_parts.dart';

/// État de la synchronisation : en ligne ou non, ce qui attend d'être
/// envoyé, appareils à portée.
class SyncScreen extends StatelessWidget {
  const SyncScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final layout = AppLayout.of(context);
    return SyncBuilder(
      builder: (context, data) => AppPage(
        navigation: true,
        topBar: MainTopBar(
          title: 'Synchronisation',
          subtitle: '',
          search: false,
          serviceSelector: false,
          account: false,
          leading: layout.isPhone ? TopBarLeading.back : TopBarLeading.none,
          onLeading: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.settings);
            }
          },
        ),
        body: switch (layout) {
          AppLayout.phone => SyncOverview(data: data),
          AppLayout.tablet => SplitPanes(
            children: [
              Pane(
                divider: PaneDivider.right,
                child: SyncOverview(data: data, nearbyMeta: false),
              ),
              Pane(
                width: AppDimens.sharePaneWidth,
                child: QrSharePanel(data: data),
              ),
            ],
          ),
          AppLayout.desktop => _DesktopSync(data: data),
        },
        footer: !layout.isPhone
            ? null
            : FormFooter(
                children: [
                  AppButton(
                    label: 'Échanger par QR code',
                    icon: AppIcons.qrCode,
                    expand: true,
                    onPressed: () => context.push(AppRoutes.syncShare),
                  ),
                ],
              ),
      ),
    );
  }
}

class _DesktopSync extends StatelessWidget {
  const _DesktopSync({required this.data});

  final SyncData data;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(AppDimens.space24),
    children: [
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SyncStateCard(
                icon: AppIcons.wifiOff,
                title: data.stateTitleDesktop,
                detail: data.stateDetail,
                link: 'Actualiser',
              ),
            ),
            const SizedBox(width: AppDimens.space20),
            Expanded(
              child: SyncStateCard(
                icon: AppIcons.sync,
                title: '${counted(data.pendingCount, 'changement')} à envoyer',
                detail: data.pendingSummary,
                outlined: true,
                trailing: AppButton(
                  label: 'Réessayer',
                  style: AppButtonStyle.secondary,
                  onPressed: () {
                    final refresh = AppRefreshScope.maybeOf(context);
                    if (refresh != null) {
                      refresh.refresh();
                    } else {
                      context.read<SyncBloc>().add(const SyncRequested());
                    }
                  },
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: AppDimens.space20),
      const SectionHeader(
        title: "Appareils de l'établissement",
        meta: 'dernier échange et changements en attente',
        padding: EdgeInsets.fromLTRB(
          AppDimens.space0,
          AppDimens.space20,
          AppDimens.space16,
          AppDimens.space8,
        ),
      ),
      DeviceTable(devices: data.devices),
      AppButton(
        label: 'Échanger par Wi-Fi local',
        onPressed: () => context.push(AppRoutes.syncExchange),
      ),
      if (data.conflicts.isNotEmpty)
        AppButton(
          label: '${data.conflicts.length} champs à revoir',
          onPressed: () => context.push(AppRoutes.syncConflict),
        ),
      const SizedBox(height: AppDimens.space20),
      Text(
        "Un appareil « en retard » a des données que les autres n'ont pas "
        "encore. Rapprochez-le d'un appareil à jour ou d'une connexion.",
        style: context.text.caption,
      ),
    ],
  );
}
