import 'package:lopitalo/core/clinical/counted.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/buttons/edit_delete_actions.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import '../../domain/entities/registration_draft.dart';
import '../../domain/usecases/edit_registration.dart';
import '../bloc/establishment_bloc.dart';
import 'registration_editor.dart';
import 'registration_room_editor.dart';

/// Actions disponibles sur une salle et sur chacun de ses lits.
class RegistrationRoomCard extends StatelessWidget {
  const RegistrationRoomCard({
    super.key,
    required this.room,
    required this.index,
  });
  final RoomDraft room;
  final int index;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListRow(
          title: room.name,
          subtitle: counted(room.beds.length, 'lit'),
          padding: const EdgeInsets.symmetric(horizontal: AppDimens.space8),
          trailing: EditDeleteActions(
            name: room.name,
            deleteMessage:
                'Les lits de cette salle seront aussi supprimés du brouillon.',
            onEdit: () =>
                RegistrationRoomEditor.show(context, room: room, index: index),
            onDelete: () => context.read<EstablishmentBloc>().add(
              RegistrationEdited(
                RegistrationField.removeRoom,
                '',
                index: index,
              ),
            ),
          ),
        ),
        SizedBox(
          height: (room.beds.length * AppDimens.rowMinHeight)
              .clamp(
                AppDimens.space0,
                AppDimens.countryListHeightRatio *
                    MediaQuery.sizeOf(context).height,
              )
              .toDouble(),
          child: ListView.builder(
            itemCount: room.beds.length,
            itemBuilder: (context, bedIndex) {
              final bed = room.beds[bedIndex];
              return ListRow(
                title: bed,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimens.space8,
                ),
                trailing: EditDeleteActions(
                  name: bed,
                  onEdit: () => RegistrationEditor.show(
                    context,
                    field: RegistrationField.saveBed,
                    index: index,
                    values: {'name': bed, 'original': bed},
                  ),
                  onDelete: () => context.read<EstablishmentBloc>().add(
                    RegistrationEdited(RegistrationField.removeBed, {
                      'original': bed,
                    }, index: index),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    ),
  );
}
