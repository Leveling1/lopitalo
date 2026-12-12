import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../themes/app_diemens.dart';

/// Les trois tailles d'écran de Lopitalo.
enum AppLayout {
  /// Téléphone : une colonne, barre de navigation en bas.
  phone,

  /// Tablette : deux colonnes ; navigation en bas en portrait, rail à gauche
  /// en paysage.
  tablet,

  /// Ordinateur : menu latéral, barre du haut avec recherche, panneaux.
  desktop;

  /// Taille d'écran courante.
  static AppLayout of(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return fromSize(size, isDesktopPlatform: _isDesktopPlatform);
  }

  /// Taille d'écran pour [size]. Sur une tablette tactile en paysage, on
  /// garde la mise en page tablette (rail à gauche), sauf sur un très grand
  /// écran.
  static AppLayout fromSize(Size size, {bool isDesktopPlatform = false}) {
    if (size.width >= AppDimens.breakpointWideDesktop) return desktop;
    if (isDesktopPlatform && size.width >= AppDimens.breakpointDesktop) {
      return desktop;
    }
    if (size.shortestSide >= AppDimens.breakpointTablet ||
        size.width >= AppDimens.breakpointDesktop) {
      return tablet;
    }
    return phone;
  }

  static bool get _isDesktopPlatform =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.windows ||
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.linux;

  /// Vrai sur tablette en portrait : la navigation reste en bas.
  static bool tabletNavAtBottom(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return size.height > size.width;
  }

  bool get isPhone => this == phone;
  bool get isTablet => this == tablet;
  bool get isDesktop => this == desktop;

  /// Marge horizontale des pages.
  double get pagePadding => switch (this) {
    phone => AppDimens.pagePadding,
    tablet => AppDimens.pagePaddingTablet,
    desktop => AppDimens.pagePaddingDesktop,
  };
}

/// Choisit la mise en page selon la taille d'écran.
///
/// [tablet] et [desktop] sont facultatifs : sans eux, la mise en page plus
/// petite est utilisée.
class ResponsiveLayout extends StatelessWidget {
  const ResponsiveLayout({
    super.key,
    required this.phone,
    this.tablet,
    this.desktop,
  });

  final WidgetBuilder phone;
  final WidgetBuilder? tablet;
  final WidgetBuilder? desktop;

  @override
  Widget build(BuildContext context) {
    return switch (AppLayout.of(context)) {
      AppLayout.phone => phone(context),
      AppLayout.tablet => (tablet ?? phone)(context),
      AppLayout.desktop => (desktop ?? tablet ?? phone)(context),
    };
  }
}
