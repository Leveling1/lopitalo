import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/forms/app_chip.dart';
import 'package:lopitalo/core/widgets/layout/card_grid.dart';
import 'package:lopitalo/features/ward/domain/entities/ward_plan.dart';
import 'package:lopitalo/features/ward/presentation/widgets/bed_card.dart';

/// Filtres du plan (« Tous · 18 »…).
class WardFilters extends StatelessWidget {
  const WardFilters({super.key, required this.filters});

  final List<(String, int)> filters;

  @override
  Widget build(BuildContext context) => ChipWrap(
    children: [
      for (var i = 0; i < filters.length; i++)
        AppChip(
          label: '${filters[i].$1} · ${filters[i].$2}',
          selected: i == 0,
          onTap: () {},
        ),
    ],
  );
}

/// Salles du service, chacune avec sa grille de lits.
class WardRooms extends StatelessWidget {
  const WardRooms({
    super.key,
    required this.rooms,
    required this.columns,
    required this.onBed,
    this.selectedBed,
    this.gap = AppDimens.space8,
    this.horizontalPadding = AppDimens.space16,
  });

  final List<WardRoom> rooms;
  final int columns;
  final ValueChanged<WardBed> onBed;
  final String? selectedBed;
  final double gap;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final room in rooms) ...[
          SectionHeader(
            title: room.name,
            meta: room.occupancy,
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              AppDimens.space18,
              horizontalPadding,
              AppDimens.space10,
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            child: CardGrid(
              columns: columns,
              gap: gap,
              children: [
                for (final bed in room.beds)
                  BedCard(
                    bed: bed,
                    selected: bed.bed == selectedBed,
                    onTap: () => onBed(bed),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
