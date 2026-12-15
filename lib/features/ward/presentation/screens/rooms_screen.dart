import 'package:lopitalo/core/widgets/forms/app_dropdown.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/core/widgets/overlays/add_room_sheet.dart';
import 'package:lopitalo/features/ward/presentation/bloc/ward_bloc.dart';
import 'package:lopitalo/features/ward/presentation/widgets/room_settings_card.dart';
import 'package:lopitalo/features/ward/presentation/widgets/room_action_feedback.dart';
import 'package:lopitalo/features/ward/presentation/widgets/ward_builder.dart';

/// Salles et lits du service, modifiables par un administrateur.
class RoomsScreen extends StatelessWidget {
  const RoomsScreen({super.key});

  @override
  Widget build(BuildContext context) => WardBuilder(
    builder: (context, data) => AppPage(
      refreshable: true,
      topBar: AppTopBar(
        title: 'Salles et lits',
        subtitle: '${data.service} · réservé aux administrateurs',
        leading: TopBarLeading.back,
      ),
      footer: const RoomActionFeedback(),
      body: CenteredContent(
        child: BlocBuilder<WardBloc, WardState>(
          buildWhen: (a, b) =>
              a.actionStatus != b.actionStatus ||
              a.actionFailure != b.actionFailure,
          builder: (context, state) => ListView.separated(
            padding: const EdgeInsets.all(AppDimens.space16),
            itemCount: data.rooms.length + 2,
            separatorBuilder: (_, _) =>
                const SizedBox(height: AppDimens.listGap),
            itemBuilder: (context, index) {
              final busy = state.actionStatus == LoadStatus.loading;
              if (index == 0) {
                return AppField(
                  label: 'Service',
                  child: AppDropdown(
                    label: 'Choisir un service',
                    value: data.serviceId,
                    options: busy
                        ? const []
                        : [for (final service in data.services) service.id],
                    optionLabel: (id) =>
                        data.services.firstWhere((s) => s.id == id).name,
                    onChanged: (id) =>
                        context.read<WardBloc>().add(WardServiceSelected(id)),
                  ),
                );
              }
              if (index <= data.rooms.length) {
                return RoomSettingsCard(
                  room: data.rooms[index - 1],
                  busy: busy,
                );
              }
              return AppButton(
                label: 'Ajouter une salle',
                isLoading: busy,
                icon: AppIcons.add,
                style: AppButtonStyle.secondary,
                expand: true,
                onPressed: busy || data.serviceId.isEmpty
                    ? null
                    : () async {
                        final bloc = context.read<WardBloc>();
                        final room = await AddRoomSheet.show(
                          context,
                          name: data.newRoom.name,
                          prefix: data.newRoom.prefix,
                          beds: [for (final b in data.newRoom.beds) b.bed],
                        );
                        if (room == null || bloc.isClosed) return;
                        bloc.add(
                          WardRoomAdded(room.name, room.prefix, room.bedCount),
                        );
                      },
              );
            },
          ),
        ),
      ),
    ),
  );
}
