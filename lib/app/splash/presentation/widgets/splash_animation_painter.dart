import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/themes/app_colors.dart';
import '../../../../core/widgets/lopitalo_logo.dart';

/// Déroulé de l'animation, en millisecondes (planche validée, variante B).
abstract final class SplashTimeline {
  /// Le monogramme reste seul au centre (comme l'écran natif).
  static const double holdEnd = 300;

  /// Le L rétrécit et glisse à sa place de première lettre.
  static const double lMoveEnd = 750;

  /// Le rond part du logo et roule, en arc, jusqu'à la fin du mot.
  static const double dotMoveStart = 450;
  static const double dotMoveEnd = 1150;

  /// « opital » apparaît lettre par lettre, de gauche à droite.
  static const double lettersStart = 600;
  static const double letterStagger = 75;
  static const double letterDuration = 250;

  /// Fin : le nom reste affiché jusqu'ici.
  static const double end = 1500;
}

/// Dessine l'animation « monogramme Lo → Lopitalo » à l'instant [time] (ms).
class SplashAnimationPainter extends CustomPainter {
  SplashAnimationPainter({required this.time}) : super(repaint: time);

  final ValueListenable<double> time;

  /// Taille du glyphe au départ : identique à l'écran natif
  /// (assets/logo/splash_mark.png, 448 px lus en 4x = 112 dp).
  static const double startGlyphSize = 112;

  LopitaloNameLayout? _name;

  static double _progress(double t, double start, double end) =>
      ((t - start) / (end - start)).clamp(0.0, 1.0);

  @override
  void paint(Canvas canvas, Size size) {
    // Au tout premier affichage, Android peut donner une fenêtre de taille
    // nulle : la police vaudrait 0 et le nom ne pourrait pas être mis en page.
    if (size.isEmpty) return;
    final ms = time.value;
    final center = size.center(Offset.zero);
    final fontSize = math.min(size.width * 0.15, 64.0);
    if (_name?.fontSize != fontSize) {
      _name?.dispose();
      _name = LopitaloNameLayout(fontSize: fontSize, color: AppColors.white);
    }
    final name = _name!;
    // Le nom final est centré horizontalement, son L centré verticalement.
    final origin = Offset(
      center.dx - name.size.width / 2,
      center.dy - name.lRect.center.dy,
    );

    // Monogramme de départ : le L occupe tout le carré du glyphe.
    const g = LopitaloLogoGeometry.glyphBounds;
    final glyph = Rect.fromCenter(
      center: center,
      width: startGlyphSize,
      height: startGlyphSize,
    );
    final scale = startGlyphSize / g.width;

    // 1. Le L : même forme du début à la fin, seule sa taille change.
    final lMove = Curves.easeInOutCubic.transform(
      _progress(ms, SplashTimeline.holdEnd, SplashTimeline.lMoveEnd),
    );
    LopitaloNameLayout.paintL(
      canvas,
      Rect.lerp(glyph, name.lRect.shift(origin), lMove)!,
      Paint()..color = AppColors.white,
    );

    // 2. « opital », lettre par lettre, avec une légère montée.
    for (var i = 0; i < name.letterCount; i++) {
      final start =
          SplashTimeline.lettersStart + i * SplashTimeline.letterStagger;
      final a = Curves.easeOutCubic.transform(
        _progress(ms, start, start + SplashTimeline.letterDuration),
      );
      name.paintLetter(
        canvas,
        i,
        origin + Offset(0, (1 - a) * 0.25 * fontSize),
        opacity: a,
      );
    }

    // 3. Le rond, dessiné par-dessus : il décrit un arc et devient le « o » final.
    final dotMove = Curves.easeInOutCubic.transform(
      _progress(ms, SplashTimeline.dotMoveStart, SplashTimeline.dotMoveEnd),
    );
    final dotStart =
        glyph.topLeft + (LopitaloLogoGeometry.dotCenter - g.topLeft) * scale;
    final dot =
        Offset.lerp(dotStart, origin + name.dotCenter, dotMove)! -
        Offset(0, math.sin(math.pi * dotMove) * 0.35 * fontSize);
    canvas.drawCircle(
      dot,
      lerpDouble(
        LopitaloLogoGeometry.dotRadius * scale,
        name.dotRadius,
        dotMove,
      )!,
      Paint()..color = AppColors.orange,
    );
  }

  @override
  bool shouldRepaint(SplashAnimationPainter oldDelegate) =>
      oldDelegate.time != time;

  void dispose() {
    _name?.dispose();
    _name = null;
  }
}
