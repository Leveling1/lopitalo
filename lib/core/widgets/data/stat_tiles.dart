import 'package:flutter/widgets.dart';

import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';

/// Un chiffre et son libellé.
class StatItem {
  const StatItem(this.value, this.label, {this.alert = false});

  final String value;
  final String label;

  /// Chiffre en rouge (alertes).
  final bool alert;
}

/// Tuiles de chiffres simples, sur fond bleu très clair.
class StatTiles extends StatelessWidget {
  const StatTiles({super.key, required this.items, this.columns = 3});

  final List<StatItem> items;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += columns) {
      final slice = items.skip(i).take(columns).toList();
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var k = 0; k < columns; k++) ...[
                if (k > 0) const SizedBox(width: AppDimens.space8),
                Expanded(
                  child: k < slice.length
                      ? _StatTile(item: slice[k])
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      );
    }
    return Column(
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) const SizedBox(height: AppDimens.space8),
          rows[i],
        ],
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.item});

  final StatItem item;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(AppDimens.space12),
      decoration: AppShapes.box(color: p.surfaceTint),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.value,
            style: context.text.stat.copyWith(
              color: item.alert ? p.urgent : p.ink,
            ),
          ),
          const SizedBox(height: AppDimens.space4),
          Text(item.label, style: context.text.caption),
        ],
      ),
    );
  }
}
