import 'package:flutter/widgets.dart';

import '../../animations/loop/loop_clock.dart';
import '../../enums/enums.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../icons/app_icon.dart';

/// Scène d'illustration de 312 × 296, agrandie par [scale].
///
/// Les éléments sont placés en coordonnées de la scène d'origine ; l'horloge
/// [LoopClock] les anime ensemble.
class IllustrationScene extends StatelessWidget {
  const IllustrationScene({
    super.key,
    required this.children,
    this.scale = 1,
    this.halo = true,
  });

  final List<Widget> children;
  final double scale;

  /// Disque bleu très clair derrière la scène (absent sur ordinateur).
  final bool halo;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: AppDimens.illWidth * scale,
      height: AppDimens.illHeight * scale,
      child: FittedBox(
        fit: BoxFit.contain,
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: AppDimens.illWidth,
          height: AppDimens.illHeight,
          child: LoopClock(
            child: Stack(
              clipBehavior: Clip.none,
              children: [if (halo) const _Halo(), ...children],
            ),
          ),
        ),
      ),
    );
  }
}

class _Halo extends StatelessWidget {
  const _Halo();

  // Arrêts du dégradé radial (comme la maquette : plein jusqu'à 58 %).
  static const _solidStop = 0.58;
  static const _fadeStop = 0.71;

  // Cercle jusqu'au coin de la boîte (« farthest-corner » en CSS) : √2 / 2.
  static const _cornerRadius = 0.7071;

  @override
  Widget build(BuildContext context) {
    final c = context.palette.surfaceTint;
    return Positioned(
      left: AppDimens.illHaloLeft,
      top: AppDimens.illHaloTop,
      width: AppDimens.illHaloSize,
      height: AppDimens.illHaloSize,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [c, c, c.withValues(alpha: 0)],
            stops: const [0, _solidStop, _fadeStop],
            radius: _cornerRadius,
          ),
        ),
      ),
    );
  }
}

/// Carte blanche flottante d'une illustration.
class IllCard extends StatelessWidget {
  const IllCard({super.key, required this.child, this.padding, this.height});

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      height: height,
      padding: padding,
      decoration: AppShapes.box(
        color: p.surface,
        radius: AppDimens.radiusLg,
        borderColor: p.lineSoft,
        borderWidth: AppDimens.borderThin,
        shadows: AppShapes.floating(p),
      ),
      child: child,
    );
  }
}

/// Deux cartes fantômes empilées derrière la carte principale.
class IllGhosts extends StatelessWidget {
  const IllGhosts({super.key, required this.top, required this.height});

  final double top;
  final double height;

  static const _backOpacity = 0.45;
  static const _frontOpacity = 0.8;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        _ghost(context, 2, _backOpacity),
        _ghost(context, 1, _frontOpacity),
      ],
    );
  }

  Widget _ghost(BuildContext context, int step, double opacity) {
    final inset = AppDimens.illCardInset + AppDimens.illGhostStep * step;
    return Positioned(
      left: inset,
      right: inset,
      top: top + AppDimens.illGhostTopStep * step,
      height: height,
      child: Opacity(opacity: opacity, child: const IllGhostBox()),
    );
  }
}

/// Fond d'une carte fantôme.
class IllGhostBox extends StatelessWidget {
  const IllGhostBox({super.key, this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      decoration: AppShapes.box(
        color: p.surface,
        radius: AppDimens.radiusLg,
        borderColor: p.lineSoft,
        borderWidth: AppDimens.borderThin,
        shadows: AppShapes.soft(p),
      ),
      child: child,
    );
  }
}

/// Carré d'icône (bleu ciel, ou rose pour une alerte).
class IllIconBox extends StatelessWidget {
  const IllIconBox(this.icon, {super.key, this.alert = false});

  final AppIcons icon;
  final bool alert;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: AppDimens.illIconBox,
      height: AppDimens.illIconBox,
      decoration: AppShapes.box(
        color: alert ? p.urgentTint : p.brand,
        radius: AppDimens.radiusSm,
      ),
      alignment: Alignment.center,
      child: AppIcon(
        icon,
        size: AppDimens.illIcon,
        color: alert ? p.urgent : p.onDark,
      ),
    );
  }
}

/// Petite étiquette de priorité des illustrations.
class IllPriority extends StatelessWidget {
  const IllPriority(this.label, this.tone, {super.key});

  final String label;
  final PriorityTone tone;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final (bg, fg) = switch (tone) {
      PriorityTone.standard => (p.priorityStandard, p.onPriorityStandard),
      PriorityTone.watch => (p.priorityWatch, p.onPriorityWatch),
      PriorityTone.urgent => (p.priorityUrgent, p.onPriorityUrgent),
    };
    return Container(
      height: AppDimens.illMiniPriorityHeight,
      padding: const EdgeInsets.symmetric(horizontal: AppDimens.space6),
      decoration: AppShapes.box(color: bg, radius: AppDimens.illRadiusMini),
      alignment: Alignment.center,
      child: Text(
        label,
        style: context.text.illPriority.copyWith(color: fg),
        maxLines: 1,
        softWrap: false,
      ),
    );
  }
}

/// Titre et sous-titre d'une carte d'illustration.
class IllTitle extends StatelessWidget {
  const IllTitle({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        title,
        style: context.text.illTitle,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.clip,
      ),
      if (subtitle != null)
        Text(
          subtitle!,
          style: context.text.illText,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.clip,
        ),
    ],
  );
}
