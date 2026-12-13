import 'package:flutter/widgets.dart';
import '../../domain/entities/registration_draft.dart';
import '../../domain/usecases/edit_registration.dart';
import 'registration_editor.dart';

/// Le même formulaire sert à créer une salle ou à modifier sa série de lits.
abstract final class RegistrationRoomEditor {
  static void show(BuildContext context, {RoomDraft? room, int? index}) =>
      RegistrationEditor.show(
        context,
        field: RegistrationField.addRoom,
        index: index,
        values: {
          'name': room?.name ?? '',
          'prefix': room?.prefix ?? '',
          'count': room == null ? '' : '${room.beds.length}',
        },
      );
}
