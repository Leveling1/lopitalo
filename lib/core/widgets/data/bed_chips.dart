import 'package:lopitalo/core/clinical/counted.dart';
import 'package:flutter/widgets.dart';

import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';

/// Lits d'une salle, en petites cases (A1, A2…).
class BedChips extends StatelessWidget {
  const BedChips({super.key, required this.beds});

  final List<String> beds;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Wrap(
      spacing: AppDimens.space6,
      runSpacing: AppDimens.space6,
      children: [
        for (final bed in beds)
          Container(
            constraints: const BoxConstraints(
              minWidth: AppDimens.bedChipMinWidth,
            ),
            height: AppDimens.bedChipHeight,
            padding: const EdgeInsets.symmetric(horizontal: AppDimens.space6),
            decoration: AppShapes.box(
              color: p.surface,
              radius: AppDimens.radiusSm,
              borderColor: p.line,
            ),
            alignment: Alignment.center,
            child: Text(bed, style: context.text.bedChip),
          ),
      ],
    );
  }
}

/// Salle et ses lits, sur fond bleu très clair.
class RoomCard extends StatelessWidget {
  const RoomCard({
    super.key,
    required this.name,
    required this.beds,
    this.trailing,
  });

  final String name;
  final List<String> beds;

  /// Texte à droite (par défaut : « 6 lits »).
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimens.space16,
        vertical: AppDimens.space14,
      ),
      decoration: AppShapes.box(color: context.palette.surfaceTint),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(name, style: t.item)),
              Text(trailing ?? counted(beds.length, 'lit'), style: t.subtitle),
            ],
          ),
          const SizedBox(height: AppDimens.space10),
          BedChips(beds: beds),
        ],
      ),
    );
  }
}
