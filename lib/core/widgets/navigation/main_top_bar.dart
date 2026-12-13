import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../routes/app_routes.dart';
import '../../themes/app_diemens.dart';
import '../../session/session.dart';
import '../../session/session_cubit.dart';
import '../buttons/app_icon_button.dart';
import '../icons/app_icon.dart';
import '../layout/app_layout.dart';
import '../overlays/account_sheet.dart';
import 'account_button.dart';
import 'app_top_bar.dart';
import 'desktop_top_bar.dart';

/// Barre du haut d'un écran principal, à placer dans `Scaffold.appBar`
/// (via `AppPage`) : une `AppBar` à chaque taille d'écran.
///
/// Téléphone et tablette : titre, précision, recherche et compte.
/// Ordinateur : titre, état de la synchronisation, recherche, service affiché.
class MainTopBar extends StatelessWidget implements PreferredSizeWidget {
  const MainTopBar({
    super.key,
    required this.title,
    this.subtitle,
    this.desktopTitle,
    this.search = true,
    this.alerts = true,
    this.searchHint = 'Rechercher un patient, un lit',
    this.serviceSelector = true,
    this.actions = const [],
    this.account = true,
    this.desktopExtra = const [],
    this.leading = TopBarLeading.none,
    this.onLeading,
    this.onSearch,
  });

  final String title;

  /// Par défaut : le nom de l'établissement ; vide : aucune précision.
  final String? subtitle;
  final String? desktopTitle;
  final bool search;
  final VoidCallback? onSearch;
  final bool alerts;
  final String searchHint;

  /// Sélecteur du service affiché (ordinateur).
  final bool serviceSelector;

  /// Boutons ajoutés après la recherche (téléphone, tablette).
  final List<Widget> actions;

  /// Initiales de la personne, qui ouvrent la feuille « Compte ».
  final bool account;

  /// Éléments ajoutés après le titre (ordinateur).
  final List<Widget> desktopExtra;

  /// Flèche de retour (écran principal ouvert hors de la barre du bas).
  final TopBarLeading leading;
  final VoidCallback? onLeading;

  /// Hauteur la plus grande (ordinateur) : le `Scaffold` place le contenu
  /// sous la hauteur réelle de la barre.
  @override
  Size get preferredSize =>
      const Size.fromHeight(AppDimens.desktopTopBarHeight);

  @override
  Widget build(BuildContext context) {
    final session = context.select<SessionCubit, Session?>((c) => c.state);
    void openSearch() {
      if (onSearch != null) {
        onSearch!();
      } else {
        context.push(AppRoutes.patientSearch);
      }
    }

    final alertButton = AppIconButton(
      icon: AppIcons.bell,
      label: 'Alertes',
      badge: (session?.alertCount ?? 0) > 0 ? session!.alertCount : null,
      onPressed: () => context.push(AppRoutes.alerts),
    );
    if (AppLayout.of(context).isDesktop) {
      return DesktopTopBar(
        title: desktopTitle ?? title,
        syncStatus: session?.syncStatus,
        onSync: () => context.go(AppRoutes.sync),
        searchHint: search ? searchHint : null,
        onSearch: openSearch,
        serviceName: serviceSelector ? session?.serviceName : null,
        onService: () => AccountSheet.show(context),
        extra: [...desktopExtra, if (alerts) alertButton, ...actions],
      );
    }
    final sub = subtitle ?? session?.establishmentName;
    return AppTopBar(
      title: title,
      subtitle: (sub == null || sub.isEmpty) ? null : sub,
      leading: leading,
      onLeading: onLeading,
      actions: [
        if (search)
          AppIconButton(
            icon: AppIcons.search,
            label: 'Rechercher',
            onPressed: openSearch,
          ),
        if (alerts) alertButton,
        ...actions,
        if (account) const AccountButton(),
      ],
    );
  }
}
