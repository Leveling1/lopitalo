import 'package:flutter/widgets.dart';

import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';

/// Une ligne d'une [KeyValueList] : libellé et valeur.
class KeyValue {
  const KeyValue(
    this.label,
    this.value, {
    this.mono = false,
    this.valueColor,
    this.child,
  });

  final String label;
  final String value;

  /// Chiffres à chasse fixe (dates, heures, mesures).
  final bool mono;
  final Color? valueColor;

  /// Valeur sous forme de widget (étiquette, texte composé…).
  final Widget? child;
}

/// Liste de libellés et de valeurs sur deux colonnes (admission, sortie…).
class KeyValueList extends StatelessWidget {
  const KeyValueList({super.key, required this.items});

  final List<KeyValue> items;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return Table(
      columnWidths: const {0: IntrinsicColumnWidth(), 1: FlexColumnWidth()},
      defaultVerticalAlignment: TableCellVerticalAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        for (var i = 0; i < items.length; i++)
          TableRow(
            children: [
              Padding(
                padding: EdgeInsets.only(
                  right: AppDimens.space16,
                  bottom: i == items.length - 1 ? 0 : AppDimens.space8,
                ),
                child: Text(items[i].label, style: t.body),
              ),
              Padding(
                padding: EdgeInsets.only(
                  bottom: i == items.length - 1 ? 0 : AppDimens.space8,
                ),
                child:
                    items[i].child ??
                    Text(
                      items[i].value,
                      style: (items[i].mono ? t.mono : t.tableCellBold)
                          .copyWith(
                            fontSize: t.tableCellBold.fontSize,
                            color: items[i].valueColor,
                          ),
                    ),
              ),
            ],
          ),
      ],
    );
  }
}
