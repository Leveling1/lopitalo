import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/buttons/app_icon_button.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/overlays/app_sheet.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';
import 'package:lopitalo/features/ward/domain/entities/ward_plan.dart';
import 'package:lopitalo/features/ward/presentation/bloc/ward_bloc.dart';
import 'edit_room_sheet.dart';

/// Carte sans contrainte infinie, utilisable avec de grands caractères.
class RoomSettingsCard extends StatelessWidget {
  const RoomSettingsCard({super.key, required this.room, required this.busy});
  final WardRoom room;
  final bool busy;

  @override
  Widget build(BuildContext context) => AppCard(
    style: AppCardStyle.outlined,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(room.name, style: context.text.item)),
            AppIconButton(
              icon: AppIcons.edit,
              label: 'Modifier ${room.name}',
              onPressed: busy
                  ? null
                  : () async {
                      final bloc = context.read<WardBloc>();
                      final result = await EditRoomSheet.show(context, room);
                      if (result != null && !bloc.isClosed) {
                        bloc.add(WardRoomUpdated(result));
                      }
                    },
            ),
          ],
        ),
        Text(room.summary, style: context.text.subtitle),
        const SizedBox(height: AppDimens.space8),
        AppButton(
          label: 'Supprimer la salle',
          style: AppButtonStyle.danger,
          expand: true,
          onPressed: busy
              ? null
              : () async {
                  final bloc = context.read<WardBloc>();
                  final confirmed = await showAppSheet<bool>(
                    context: context,
                    builder: (sheetContext) => AppSheet(
                      children: [
                        Text(
                          'Supprimer ${room.name} ?',
                          style: sheetContext.text.titleLarge,
                        ),
                        Text(
                          'La salle et ses lits seront supprimés. Tous les lits '
                          'doivent être vides.',
                          style: sheetContext.text.subtitle,
                        ),
                        AppButton(
                          label: 'Supprimer',
                          style: AppButtonStyle.danger,
                          expand: true,
                          onPressed: () => Navigator.of(sheetContext).pop(true),
                        ),
                        AppButton(
                          label: 'Annuler',
                          style: AppButtonStyle.secondary,
                          expand: true,
                          onPressed: () =>
                              Navigator.of(sheetContext).pop(false),
                        ),
                      ],
                    ),
                  );
                  if (confirmed == true && !bloc.isClosed) {
                    bloc.add(WardRoomDeleted(room.id));
                  }
                },
        ),
      ],
    ),
  );
}
