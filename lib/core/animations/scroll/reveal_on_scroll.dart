import 'package:flutter/material.dart';

import '../app_motion.dart';

/// Fait apparaître un élément en fondu, avec une légère montée, la première
/// fois qu'il est construit.
///
/// Dans une liste construite à la demande (`ListView.builder`, `SliverList`),
/// un élément n'est construit qu'en arrivant à l'écran : il apparaît donc au
/// défilement. [index] décale légèrement les premiers éléments pour qu'ils
/// arrivent les uns après les autres.
class RevealOnScroll extends StatefulWidget {
  const RevealOnScroll({super.key, required this.child, this.index = 0});

  final Widget child;

  /// Position dans la liste (décalage de l'apparition).
  final int index;

  @override
  State<RevealOnScroll> createState() => _RevealOnScrollState();
}

class _RevealOnScrollState extends State<RevealOnScroll>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.reveal,
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: AppMotion.emphasized,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (AppMotion.reduced(context)) {
      _controller.value = 1;
      return;
    }
    final step = widget.index.clamp(0, AppMotion.staggerMaxItems);
    Future<void>.delayed(AppMotion.stagger * step, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _curve.value,
        child: Transform.translate(
          offset: Offset(0, AppMotion.revealOffset * (1 - _curve.value)),
          child: child,
        ),
      ),
    );
  }
}
