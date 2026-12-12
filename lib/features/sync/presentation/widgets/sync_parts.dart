import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_link_button.dart';
import 'package:lopitalo/core/widgets/data/app_table.dart';
import 'package:lopitalo/core/widgets/data/icon_box.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/data/status_dot.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/features/sync/domain/entities/sync_data.dart';

/// Carte d'état : icône, titre, précision, action à droite ou en lien.
class SyncStateCard extends StatelessWidget {
  const SyncStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.detail,
    this.link,
    this.trailing,
    this.outlined = false,
  });

  final AppIcons icon;
  final String title;
  final String detail;
  final String? link;
  final Widget? trailing;

  /// Fond blanc et contour (au lieu du bleu très clair).
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    return Container(
      padding: const EdgeInsets.all(AppDimens.space16),
      decoration: AppShapes.box(
        color: outlined ? p.surface : p.surfaceTint,
        radius: AppDimens.radiusLg,
        borderColor: outlined ? p.line : null,
        borderWidth: AppDimens.border,
      ),
      child: Row(
        children: [
          IconBox(
            icon,
            tone: outlined ? IconBoxTone.tint : IconBoxTone.surface,
          ),
          const SizedBox(width: AppDimens.space14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: t.item),
                Text(detail, style: t.subtitle),
                if (link != null)
                  AppLinkButton(label: link!, dense: true, onPressed: () {}),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: AppDimens.space14),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// État, changements à envoyer, appareils à proximité.
class SyncOverview extends StatelessWidget {
  const SyncOverview({super.key, required this.data, this.nearbyMeta = true});

  final SyncData data;
  final bool nearbyMeta;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimens.space16,
            AppDimens.space16,
            AppDimens.space16,
            AppDimens.space0,
          ),
          child: SyncStateCard(
            icon: AppIcons.wifiOff,
            title: data.stateTitle,
            detail: data.stateDetail,
            link: 'Réessayer le serveur',
          ),
        ),
        SectionHeader(
          title: 'À envoyer',
          meta: '${data.pendingCount} changements',
        ),
        DividedColumn(
          children: [
            for (final (label, n) in data.pending)
              ListRow(
                minHeight: AppDimens.pendingRowHeight,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimens.space16,
                ),
                titleWidget: Text(label, style: t.bodyInk),
                trailing: Text('$n', style: t.mono),
              ),
          ],
        ),
        SectionHeader(
          title: 'Appareils à proximité',
          meta: nearbyMeta ? 'sans internet' : null,
        ),
        DividedColumn(
          children: [
            for (final (name, detail) in data.nearby)
              ListRow(
                minHeight: AppDimens.taskRowHeight,
                leading: const IconBox(
                  AppIcons.phone,
                  size: AppDimens.alertIconBox,
                ),
                title: name,
                subtitle: detail,
                chevron: true,
                onTap: () => context.push(AppRoutes.syncExchange),
              ),
          ],
        ),
      ],
    );
  }
}

/// Appareils de l'établissement (ordinateur) : qui garde des données non
/// partagées.
class DeviceTable extends StatelessWidget {
  const DeviceTable({super.key, required this.devices});

  final List<SyncDevice> devices;

  @override
  Widget build(BuildContext context) => AppTable(
    columns: const [
      AppTableColumn('Appareil', flex: 1.6),
      AppTableColumn('Service', flex: 1),
      AppTableColumn('Dernier échange', flex: 1),
      AppTableColumn('En attente', alignEnd: true),
      AppTableColumn('État', flex: 1),
    ],
    rows: [
      for (final d in devices)
        AppTableRow([
          AppTableText(d.name, bold: true),
          AppTableText(d.service),
          AppTableText(d.lastExchange),
          AppTableText(d.pending, mono: true, bold: true, alert: d.late),
          StatusDot(label: d.status, tone: d.tone),
        ]),
    ],
  );
}
