import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../themes/app_colors.dart';
import '../themes/app_fonts.dart';
import 'lopitalo_logo.dart';

/// Mise en page du nom « Lopitalo ».
///
/// Le « L » est exactement le L du logo et le « o » final est le rond orange
/// du logo ; seules les lettres « opital » viennent de la police
/// (Atkinson Hyperlegible Next 800). Partagée par [LopitaloName] et l'écran
/// de démarrage, pour que les deux soient identiques au pixel près.
class LopitaloNameLayout {
  LopitaloNameLayout({required this.fontSize, Color color = AppColors.navy}) {
    final style = TextStyle(
      fontFamily: AppFonts.family,
      fontWeight: AppFonts.extraBold,
      fontVariations: AppFonts.weight(AppFonts.extraBold),
      fontSize: fontSize,
      height: 1,
      color: color,
    );
    _letters = [
      for (final char in middle.split(''))
        TextPainter(
          text: TextSpan(text: char, style: style),
          textDirection: TextDirection.ltr,
        )..layout(),
    ];
    final word = TextPainter(
      text: TextSpan(text: middle, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    final textBaseline = word.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    final lSide = lHeightEm * fontSize;
    final r = dotRadiusEm * fontSize;
    // Si le L ou le rond dépassent la ligne de texte, on agrandit la boîte vers le haut.
    final top = [
      0.0,
      textBaseline - lSide,
      textBaseline - 2 * r,
    ].reduce((a, b) => a < b ? a : b);
    baseline = textBaseline - top;
    lRect = Rect.fromLTWH(0, baseline - lSide, lSide, lSide);
    final textLeft = lSide + gapAfterLEm * fontSize;
    _letterOrigins = [
      for (var i = 0; i < middle.length; i++)
        Offset(
          textLeft +
              word
                  .getBoxesForSelection(
                    TextSelection(baseOffset: i, extentOffset: i + 1),
                  )
                  .first
                  .left,
          baseline - textBaseline,
        ),
    ];
    dotRadius = r;
    dotCenter = Offset(
      textLeft + word.width + gapBeforeOEm * fontSize + r,
      baseline - r + dotOvershootEm * fontSize,
    );
    size = Size(dotCenter.dx + r, word.height - top);
    word.dispose();
  }

  /// Lettres écrites avec la police, entre le L et le rond.
  static const String middle = 'opital';

  // Proportions, en fraction de la taille de police
  // (mesurées sur Atkinson Hyperlegible Next 800, aujourd'hui
  // assets/fonts/AtkinsonHyperlegibleNext-Variable.ttf à wght 800).
  /// Le L du logo est aussi haut que le « l » de la police.
  static const double lHeightEm = 0.708;
  static const double gapAfterLEm = 0.05;
  static const double gapBeforeOEm = 0.06;

  /// Le rond a la taille d'un « o » de la police (variante B validée).
  static const double dotRadiusEm = 0.267;

  /// Comme un « o », le rond descend un peu sous la ligne de base.
  static const double dotOvershootEm = 0.012;

  final double fontSize;
  late final List<TextPainter> _letters;
  late final List<Offset> _letterOrigins;

  /// Taille totale du nom.
  late final Size size;

  /// Distance du haut de la boîte à la ligne de base.
  late final double baseline;

  /// Carré du L (le L du logo occupe tout ce carré).
  late final Rect lRect;

  late final Offset dotCenter;
  late final double dotRadius;

  int get letterCount => _letters.length;

  /// Dessine le L du logo dans [rect] (carré).
  static void paintL(Canvas canvas, Rect rect, Paint paint) {
    const g = LopitaloLogoGeometry.glyphBounds;
    canvas
      ..save()
      ..translate(rect.left, rect.top)
      ..scale(rect.width / g.width, rect.height / g.height)
      ..translate(-g.left, -g.top)
      ..drawPath(LopitaloLogoGeometry.l, paint)
      ..restore();
  }

  /// Dessine la lettre [index] de [middle], décalée de [offset].
  void paintLetter(
    Canvas canvas,
    int index,
    Offset offset, {
    double opacity = 1,
  }) {
    if (opacity <= 0) return;
    final origin = offset + _letterOrigins[index];
    if (opacity >= 1) {
      _letters[index].paint(canvas, origin);
      return;
    }
    final painter = _letters[index];
    canvas.saveLayer(
      origin & painter.size,
      Paint()..color = Color.fromRGBO(0, 0, 0, opacity),
    );
    painter.paint(canvas, origin);
    canvas.restore();
  }

  /// Dessine le nom complet, coin supérieur gauche en [offset].
  void paint(Canvas canvas, Offset offset, {required Color color}) {
    paintL(canvas, lRect.shift(offset), Paint()..color = color);
    for (var i = 0; i < letterCount; i++) {
      paintLetter(canvas, i, offset);
    }
    canvas.drawCircle(
      dotCenter + offset,
      dotRadius,
      Paint()..color = AppColors.orange,
    );
  }

  void dispose() {
    for (final letter in _letters) {
      letter.dispose();
    }
  }
}

/// Le nom « Lopitalo » : L du logo, « opital » en Atkinson 800, rond orange
/// du logo en guise de « o » final.
///
/// Taille et couleur viennent de [style] (couleur par défaut : bleu marine) ;
/// la taille suit le réglage de taille du texte du téléphone.
class LopitaloName extends LeafRenderObjectWidget {
  const LopitaloName({super.key, this.style});

  final TextStyle? style;

  TextStyle _resolve(BuildContext context) =>
      DefaultTextStyle.of(context).style.merge(style);

  @override
  RenderObject createRenderObject(BuildContext context) {
    final s = _resolve(context);
    return RenderLopitaloName(
      fontSize: MediaQuery.textScalerOf(context).scale(s.fontSize ?? 14),
      color: style?.color ?? AppColors.navy,
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    RenderLopitaloName renderObject,
  ) {
    final s = _resolve(context);
    renderObject
      ..fontSize = MediaQuery.textScalerOf(context).scale(s.fontSize ?? 14)
      ..color = style?.color ?? AppColors.navy;
  }
}

/// Rendu de [LopitaloName] (expose la ligne de base pour l'alignement).
class RenderLopitaloName extends RenderBox {
  RenderLopitaloName({required this._fontSize, required this._color});

  double _fontSize;
  set fontSize(double value) {
    if (value == _fontSize) return;
    _fontSize = value;
    _clearLayout();
    markNeedsLayout();
  }

  Color _color;
  set color(Color value) {
    if (value == _color) return;
    _color = value;
    _clearLayout();
    markNeedsPaint();
  }

  LopitaloNameLayout? _layoutCache;
  LopitaloNameLayout get _name =>
      _layoutCache ??= LopitaloNameLayout(fontSize: _fontSize, color: _color);

  void _clearLayout() {
    _layoutCache?.dispose();
    _layoutCache = null;
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(_name.size);

  @override
  void performLayout() => size = computeDryLayout(constraints);

  @override
  double computeMinIntrinsicWidth(double height) => _name.size.width;

  @override
  double computeMaxIntrinsicWidth(double height) => _name.size.width;

  @override
  double computeMinIntrinsicHeight(double width) => _name.size.height;

  @override
  double computeMaxIntrinsicHeight(double width) => _name.size.height;

  @override
  double computeDistanceToActualBaseline(TextBaseline baseline) =>
      _name.baseline;

  @override
  void paint(PaintingContext context, Offset offset) =>
      _name.paint(context.canvas, offset, color: _color);

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    config
      ..isSemanticBoundary = true
      ..label = 'Lopitalo'
      ..textDirection = TextDirection.ltr;
  }

  @override
  void dispose() {
    _clearLayout();
    super.dispose();
  }
}
