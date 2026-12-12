import 'package:flutter/material.dart';

import '../app_motion.dart';

/// Rend un élément appuyable : léger enfoncement pendant l'appui, curseur
/// « main » sur ordinateur, rôle « bouton » pour l'accessibilité.
///
/// [builder] reçoit `pressed` pour changer le fond pendant l'appui (par
/// exemple une carte blanche qui devient bleu clair). Sans [onTap], l'élément
/// est affiché tel quel, sans réaction.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.builder,
    this.onTap,
    this.onLongPress,
    this.semanticLabel,
    this.scale = AppMotion.pressedScale,
    this.selected = false,
  });

  /// Construit l'élément ; `pressed` vaut vrai pendant l'appui.
  final Widget Function(BuildContext context, bool pressed) builder;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final String? semanticLabel;
  final double scale;
  final bool selected;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _pressed = false;

  void _set(bool value) {
    if (_pressed != value && mounted) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null || widget.onLongPress != null;
    final child = widget.builder(context, enabled && _pressed);
    if (!enabled) return child;
    final reduced = AppMotion.reduced(context);
    return Semantics(
      button: true,
      selected: widget.selected,
      label: widget.semanticLabel,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onLongPress: widget.onLongPress,
          onTapDown: (_) => _set(true),
          onTapUp: (_) => _set(false),
          onTapCancel: () => _set(false),
          child: AnimatedScale(
            scale: _pressed && !reduced ? widget.scale : 1,
            duration: AppMotion.press,
            curve: AppMotion.standardCurve,
            child: child,
          ),
        ),
      ),
    );
  }
}
