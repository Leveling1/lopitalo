import 'package:flutter/material.dart';

import '../../animations/press/pressable.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../icons/app_icon.dart';

/// Barre du haut de l'ordinateur : une `AppBar` (dans `Scaffold.appBar`)
/// avec le titre, l'état de la synchronisation, la recherche et le service
/// affiché.
class DesktopTopBar extends StatelessWidget implements PreferredSizeWidget {
  const DesktopTopBar({
    super.key,
    required this.title,
    this.syncStatus,
    this.onSync,
    this.searchHint,
    this.serviceName,
    this.onService,
    this.onSearch,
    this.extra = const [],
  });

  final String title;

  /// Par exemple « Hors ligne · à jour il y a 2 min ».
  final String? syncStatus;

  /// Ouvre l'écran de synchronisation.
  final VoidCallback? onSync;
  final String? searchHint;

  /// Service affiché ; ouvre la liste des services.
  final String? serviceName;
  final VoidCallback? onService;
  final VoidCallback? onSearch;

  /// Éléments ajoutés après le titre (bouton, filtre…).
  final List<Widget> extra;

  @override
  Size get preferredSize =>
      const Size.fromHeight(AppDimens.desktopTopBarHeight);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    return AppBar(
      backgroundColor: p.surface,
      automaticallyImplyLeading: false,
      toolbarHeight: AppDimens.desktopTopBarHeight,
      titleSpacing: AppDimens.space24,
      actionsPadding: const EdgeInsets.only(right: AppDimens.space24),
      shape: Border(
        bottom: BorderSide(color: p.line, width: AppDimens.borderThin),
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: t.desktopTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          for (final e in extra) ...[
            const SizedBox(width: AppDimens.space12),
            e,
          ],
          if (syncStatus != null) ...[
            const SizedBox(width: AppDimens.space12),
            Pressable(
              onTap: onSync,
              scale: 1,
              semanticLabel: 'Synchronisation : ${syncStatus!}',
              builder: (context, _) => Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimens.space4,
                ),
                child: Row(
                  children: [
                    AppIcon(
                      AppIcons.wifiOff,
                      size: AppDimens.iconLg,
                      color: p.ink,
                    ),
                    const SizedBox(width: AppDimens.space8),
                    Text(syncStatus!, style: t.offlineStatus),
                  ],
                ),
              ),
            ),
          ],
          if (searchHint != null) ...[
            const SizedBox(width: AppDimens.space12),
            Pressable(
              onTap: onSearch ?? () {},
              scale: 1,
              semanticLabel: searchHint,
              builder: (context, _) => Container(
                width: AppDimens.searchFieldWidth,
                height: AppDimens.searchFieldHeight,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimens.space14,
                ),
                decoration: AppShapes.box(color: p.surfaceTint),
                child: Row(
                  children: [
                    AppIcon(AppIcons.search, color: p.inkSecondary),
                    const SizedBox(width: AppDimens.space10),
                    Expanded(
                      child: Text(
                        searchHint!,
                        style: t.searchPlaceholder,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (serviceName != null) ...[
            const SizedBox(width: AppDimens.space12),
            SelectPill(
              icon: AppIcons.hospital,
              label: serviceName!,
              onTap: onService,
            ),
          ],
        ],
      ),
    );
  }
}

/// Sélecteur compact : icône, valeur choisie, chevron (service, période).
class SelectPill extends StatelessWidget {
  const SelectPill({super.key, required this.label, this.icon, this.onTap});

  final String label;
  final AppIcons? icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Pressable(
      onTap: onTap ?? () {},
      semanticLabel: label,
      builder: (context, pressed) => Container(
        height: AppDimens.searchFieldHeight,
        padding: const EdgeInsets.only(
          left: AppDimens.space14,
          right: AppDimens.space10,
        ),
        decoration: AppShapes.box(
          color: pressed ? p.surfaceTint : p.surface,
          borderColor: p.line,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              AppIcon(icon!, size: AppDimens.iconLg, color: p.ink),
              const SizedBox(width: AppDimens.space8),
            ],
            Text(label, style: context.text.sideNav),
            const SizedBox(width: AppDimens.space8),
            AppIcon(AppIcons.chevronDown, size: AppDimens.iconLg, color: p.ink),
          ],
        ),
      ),
    );
  }
}
