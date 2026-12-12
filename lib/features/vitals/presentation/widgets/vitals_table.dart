import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/widgets/data/app_table.dart';
import 'package:lopitalo/features/vitals/domain/entities/vitals_data.dart';

/// Tableau des valeurs, du plus récent au plus ancien.
///
/// [rows] limite le nombre de relevés ; [only] n'affiche qu'une constante
/// (dans l'ordre des séries : °C, pouls, tension, SpO₂, fréquence resp.).
class VitalsTable extends StatelessWidget {
  const VitalsTable({super.key, required this.data, this.rows, this.only});

  final VitalsData data;
  final int? rows;
  final int? only;

  static const _headers = ['°C', 'Pouls', 'TA', 'SpO₂', 'FR'];

  @override
  Widget build(BuildContext context) {
    final shown = only == null
        ? [for (var i = 0; i < _headers.length; i++) i]
        : [only!];
    final lines = rows == null
        ? data.tableRows
        : data.tableRows.take(rows!).toList();
    return AppTable(
      columns: [
        const AppTableColumn('Heure', flex: 1.6),
        for (final i in shown)
          AppTableColumn(_headers[i], flex: 1, alignEnd: true),
      ],
      rows: [
        for (final (time, cells) in lines)
          AppTableRow([
            AppTableText(time, bold: true),
            for (final i in shown)
              AppTableText(
                cells[i].$1,
                mono: true,
                bold: true,
                alert: cells[i].$2,
              ),
          ]),
      ],
    );
  }
}
