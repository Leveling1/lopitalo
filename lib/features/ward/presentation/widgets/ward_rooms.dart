import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/feedback/empty_state.dart';
import 'package:lopitalo/core/widgets/forms/app_chip.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/card_grid.dart';
import 'package:lopitalo/features/ward/domain/entities/ward_plan.dart';
import 'package:lopitalo/features/ward/presentation/bloc/ward_bloc.dart';
import 'package:lopitalo/features/ward/presentation/widgets/bed_card.dart';

/// Filtres du plan (« Tous · 18 »…).
class WardFilters extends StatelessWidget {
  const WardFilters({super.key, required this.filters});

  final List<(WardBedFilter, String, int)> filters;

  @override
  Widget build(BuildContext context) =>
      BlocSelector<WardBloc, WardState, WardBedFilter>(
        selector: (s) => s.bedFilter,
        builder: (context, current) => ChipWrap(
          children: [
            for (final (filter, label, count) in filters)
              AppChip(
                label: '$label · $count',
                selected: filter == current,
                onTap: () =>
                    context.read<WardBloc>().add(WardBedFilterChanged(filter)),
              ),
          ],
        ),
      );
}

/// Salles du service, chacune avec sa grille de lits, selon le filtre choisi.
class WardRooms extends StatelessWidget {
  const WardRooms({
    super.key,
    required this.columns,
    required this.onBed,
    this.selectedBed,
    this.gap = AppDimens.space8,
    this.horizontalPadding = AppDimens.space16,
  });

  final int columns;
  final ValueChanged<WardBed> onBed;
  final String? selectedBed;
  final double gap;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) =>
      BlocSelector<WardBloc, WardState, List<WardRoom>>(
        selector: (s) => s.visibleRooms,
        builder: (context, rooms) => rooms.isEmpty
            ? const Padding(
                padding: EdgeInsets.only(top: AppDimens.space32),
                child: EmptyState(
                  icon: AppIcons.bed,
                  title: 'Aucun lit pour ce filtre',
                  detail: 'Choisissez « Tous » pour revoir tout le plan.',
                ),
              )
            : _RoomGrids(
                rooms: rooms,
                columns: columns,
                onBed: onBed,
                selectedBed: selectedBed,
                gap: gap,
                horizontalPadding: horizontalPadding,
              ),
      );
}

class _RoomGrids extends StatelessWidget {
  const _RoomGrids({
    required this.rooms,
    required this.columns,
    required this.onBed,
    required this.selectedBed,
    required this.gap,
    required this.horizontalPadding,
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
