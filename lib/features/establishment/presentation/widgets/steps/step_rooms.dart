import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/establishment_bloc.dart';
import '../../../domain/usecases/edit_registration.dart';
import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/add_link.dart';
import '../registration_room_card.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/forms/app_chip.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/pane.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';

/// Étape 3 sur téléphone : un service à la fois, ses salles et ses lits.
class StepRooms extends StatelessWidget {
  const StepRooms({super.key, required this.data, required this.onAddRoom});

  final RegistrationDraft data;
  final VoidCallback onAddRoom;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimens.space16,
            AppDimens.space16,
            AppDimens.space16,
            AppDimens.space0,
          ),
          child: ChipWrap(
            children: [
              for (var i = 0; i < data.organisation.length; i++)
                AppChip(
                  label: data.organisation[i].shortName,
                  selected: i == data.selectedService,
                  onTap: () => context.read<EstablishmentBloc>().add(
                    RegistrationEdited(RegistrationField.selectService, i),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppDimens.space14),
        RoomList(rooms: data.selectedRooms, allRooms: data.rooms),
        if (data.services.isEmpty)
          Padding(
            padding: const EdgeInsets.all(AppDimens.space16),
            child: Text(
              'Ajoutez un service avant ses salles.',
              style: context.text.body,
            ),
          )
        else
          AddLink(label: 'Ajouter une salle', onPressed: onAddRoom),
      ],
    );
  }
}

/// Salles d'un service, l'une sous l'autre.
class RoomList extends StatelessWidget {
  const RoomList({super.key, required this.rooms, required this.allRooms});

  final List<RoomDraft> rooms;
  final List<RoomDraft> allRooms;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppDimens.space16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < rooms.length; i++) ...[
          if (i > 0) const SizedBox(height: AppDimens.listGap),
          RegistrationRoomCard(
            room: rooms[i],
            index: allRooms.indexOf(rooms[i]),
          ),
        ],
      ],
    ),
  );
}

/// Étape 3 sur grand écran : les services à gauche, les salles à droite.
class StepRoomsPanes extends StatelessWidget {
  const StepRoomsPanes({
    super.key,
    required this.data,
    required this.onAddRoom,
  });

  final RegistrationDraft data;
  final VoidCallback onAddRoom;

  @override
  Widget build(BuildContext context) {
    if (data.organisation.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(AppDimens.space16),
        child: Text(
          'Ajoutez un service avant ses salles.',
          style: context.text.body,
        ),
      );
    }
    final service = data.organisation[data.selectedService];
    return SplitPanes(
      children: [
        Pane(
          width: AppDimens.paneNarrow,
          divider: PaneDivider.right,
          child: ListView(
            padding: const EdgeInsets.only(top: AppDimens.space12),
            children: [
              const SectionHeader(title: 'Services'),
              DividedColumn(
                children: [
                  for (var i = 0; i < data.organisation.length; i++)
                    ListRow(
                      title: data.organisation[i].name,
                      trailing: _RoomCount(data.organisation[i].roomCount),
                      highlighted: i == data.selectedService,
                      onTap: () => context.read<EstablishmentBloc>().add(
                        RegistrationEdited(RegistrationField.selectService, i),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        Pane(
          child: ListView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimens.space8,
              vertical: AppDimens.space12,
            ),
            children: [
              SectionHeader(
                title: service.name,
                action: 'Ajouter une salle',
                actionIcon: AppIcons.add,
                onAction: onAddRoom,
              ),
              RoomList(rooms: data.selectedRooms, allRooms: data.rooms),
            ],
          ),
        ),
      ],
    );
  }
}

class _RoomCount extends StatelessWidget {
  const _RoomCount(this.count);

  final int count;

  @override
  Widget build(BuildContext context) =>
      Text('$count salles', style: context.text.subtitle);
}
