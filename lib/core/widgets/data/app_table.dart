import 'package:flutter/widgets.dart';

import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';

/// Une colonne d'[AppTable].
class AppTableColumn {
  const AppTableColumn(
    this.label, {
    this.flex,
    this.alignEnd = false,
    this.center = false,
  });

  final String label;

  /// Largeur partagée ; sans valeur, la colonne prend la largeur de son contenu.
  final double? flex;
  final bool alignEnd;
  final bool center;
}

/// Une ligne d'[AppTable].
class AppTableRow {
  const AppTableRow(this.cells, {this.highlighted = false, this.onTap});

  final List<Widget> cells;

  /// Ligne sélectionnée : fond bleu très clair.
  final bool highlighted;
  final VoidCallback? onTap;
}

/// Tableau de données : en-têtes gris, lignes séparées par un trait fin.
///
/// Les cellules sont des widgets ; [AppTableText] donne le style par défaut.
/// Une ligne appuyable prend un fond bleu clair pendant l'appui.
class AppTable extends StatefulWidget {
  const AppTable({
    super.key,
    required this.columns,
    required this.rows,
    this.cellPadding = const EdgeInsets.all(AppDimens.space12),
  });

  final List<AppTableColumn> columns;
  final List<AppTableRow> rows;
  final EdgeInsets cellPadding;

  @override
  State<AppTable> createState() => _AppTableState();
}

class _AppTableState extends State<AppTable> {
  /// Ligne en cours d'appui (état visuel).
  int? _pressed;

  void _press(int? row) {
    if (_pressed != row && mounted) setState(() => _pressed = row);
  }

  @override
  Widget build(BuildContext context) {
    final columns = widget.columns;
    final rows = widget.rows;
    final cellPadding = widget.cellPadding;
    final p = context.palette;
    final t = context.text;
    Alignment align(AppTableColumn c) => c.alignEnd
        ? Alignment.centerRight
        : c.center
        ? Alignment.center
        : Alignment.centerLeft;
    return Table(
      columnWidths: {
        for (var i = 0; i < columns.length; i++)
          i: columns[i].flex == null
              ? const IntrinsicColumnWidth()
              : FlexColumnWidth(columns[i].flex!),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: p.line, width: AppDimens.border),
            ),
          ),
          children: [
            for (final c in columns)
              Container(
                alignment: align(c),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimens.space12,
                  vertical: AppDimens.space10,
                ),
                child: Text(c.label, style: t.tableHeader, maxLines: 1),
              ),
          ],
        ),
        for (final (k, r) in rows.indexed)
          TableRow(
            // Ligne appuyée ou choisie : fond arrondi (squircle) ; sinon,
            // trait fin dessous.
            decoration: r.highlighted || _pressed == k
                ? AppShapes.box(
                    color: p.surfaceTint,
                    radius: AppDimens.radiusSm,
                  )
                : BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: p.line,
                        width: AppDimens.borderThin,
                      ),
                    ),
                  ),
            children: [
              for (var i = 0; i < r.cells.length; i++)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: r.onTap,
                  onTapDown: r.onTap == null ? null : (_) => _press(k),
                  onTapUp: (_) => _press(null),
                  onTapCancel: () => _press(null),
                  child: Container(
                    alignment: align(columns[i]),
                    padding: cellPadding,
                    child: DefaultTextStyle.merge(
                      style: t.tableCell,
                      child: r.cells[i],
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

/// Texte d'une cellule de tableau.
class AppTableText extends StatelessWidget {
  const AppTableText(
    this.text, {
    super.key,
    this.bold = false,
    this.mono = false,
    this.alert = false,
    this.secondary,
  });

  final String text;
  final bool bold;
  final bool mono;

  /// Valeur hors norme ou urgente : rouge.
  final bool alert;

  /// Ligne grise en dessous (rôle sous un nom…).
  final String? secondary;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final p = context.palette;
    var style = bold ? t.tableCellBold : t.tableCell;
    if (mono) {
      style = (bold ? t.mono : t.monoRegular).copyWith(
        fontSize: t.tableCell.fontSize,
        color: t.tableCell.color,
      );
    }
    // Valeur hors norme : rouge et appuyée.
    if (alert) {
      style = style
          .withWeight(t.monoStrong.fontWeight!)
          .copyWith(color: p.urgent);
    }
    final main = Text(text, style: style);
    if (secondary == null) return main;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        main,
        Text(secondary!, style: t.caption),
      ],
    );
  }
}
