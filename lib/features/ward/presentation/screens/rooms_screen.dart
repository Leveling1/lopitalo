import 'package:flutter/material.dart';
import 'package:lopitalo/core/organization/bed_labels.dart';
import 'package:lopitalo/features/ward/presentation/bloc/ward_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/buttons/app_icon_button.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/core/widgets/overlays/add_room_sheet.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';
import 'package:lopitalo/features/ward/presentation/widgets/ward_builder.dart';

/// Salles et lits du service, modifiables par un administrateur.
class RoomsScreen extends StatelessWidget {
  const RoomsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return WardBuilder(
      builder: (context, data) => AppPage(
        topBar: AppTopBar(
          title: 'Salles et lits',
          subtitle: '${data.service} · réservé aux administrateurs',
          leading: TopBarLeading.back,
        ),
        body: CenteredContent(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppDimens.space16,
              AppDimens.space16,
              AppDimens.space16,
              AppDimens.space12,
            ),
            children: [
              for (final room in data.rooms) ...[
                AppCard(
                  style: AppCardStyle.outlined,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: AppDimens.space24,
                        child: Row(
                          children: [
                            Expanded(child: Text(room.name, style: t.item)),
                            OverflowBox(
                              maxHeight: AppDimens.minTouchTarget,
                              child: AppIconButton(
                                icon: AppIcons.edit,
                                label: 'Modifier',
                                onPressed: () {},
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(room.summary, style: t.subtitle),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimens.listGap),
              ],
              AppButton(
                label: 'Ajouter une salle',
                icon: AppIcons.add,
                style: AppButtonStyle.secondary,
                expand: true,
                onPressed: () async {
                  final bloc = context.read<WardBloc>();
                  final room = await AddRoomSheet.show(
                    context,
                    name: data.newRoom.name,
                    prefix: data.newRoom.name.split(' ').last,
                    beds: [for (final b in data.newRoom.beds) b.bed],
                  );
                  if (room == null) return;
                  bloc.add(
                    WardRoomAdded(
                      room.name,
                      BedLabels.series(room.prefix, room.bedCount),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
