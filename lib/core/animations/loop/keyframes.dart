import 'package:flutter/animation.dart';

/// Une suite d'images clés, comme `@keyframes` en CSS.
///
/// [stops] associe un avancement (0 à 1) à une valeur ; entre deux images,
/// la valeur suit [curve], comme `animation-timing-function`.
class Keyframes {
  const Keyframes(this.stops, {this.curve = Curves.linear});

  final List<(double, double)> stops;
  final Curve curve;

  double at(double t) {
    if (t <= stops.first.$1) return stops.first.$2;
    for (var i = 1; i < stops.length; i++) {
      final (t1, v1) = stops[i];
      if (t <= t1) {
        final (t0, v0) = stops[i - 1];
        final span = t1 - t0;
        final local = span == 0 ? 1.0 : (t - t0) / span;
        return v0 + (v1 - v0) * curve.transform(local.clamp(0, 1));
      }
    }
    return stops.last.$2;
  }
}
