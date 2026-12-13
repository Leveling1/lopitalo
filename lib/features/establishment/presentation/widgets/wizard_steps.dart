import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';
import 'package:lopitalo/core/widgets/overlays/add_room_sheet.dart';
import 'package:lopitalo/features/establishment/presentation/widgets/steps/step_account.dart';
import 'package:lopitalo/features/establishment/presentation/widgets/steps/step_establishment.dart';
import 'package:lopitalo/features/establishment/presentation/widgets/steps/step_priorities.dart';
import 'package:lopitalo/features/establishment/presentation/widgets/steps/step_roles.dart';
import 'package:lopitalo/features/establishment/presentation/widgets/steps/step_rooms.dart';
import 'package:lopitalo/features/establishment/presentation/widgets/steps/step_services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/features/establishment/presentation/bloc/establishment_bloc.dart';

/// Textes des six étapes de l'inscription.
abstract final class WizardCopy {
  static const count = 6;

  static const labels = [
    'Établissement',
    'Services',
    'Salles et lits',
    'Rôles',
    'Priorités et alertes',
    'Votre compte',
  ];

  /// Titres sur ordinateur.
  static const titles = [
    "L'établissement",
    'Les services',
    'Salles et lits',
    'Rôles et droits',
    'Priorités et alertes',
    'Votre compte',
  ];

  /// Phrase d'introduction (null : pas d'introduction sur téléphone).
  static const intros = <String?>[
    null,
    'Les services de votre établissement. Le personnel et les patients y '
        'seront rattachés.',
    null,
    'Rôles proposés au départ. Renommez-les, changez leurs droits ou '
        'ajoutez-en.',
    null,
    "Vous serez le premier administrateur. Vous pourrez en nommer d'autres.",
  ];

  /// Introductions sur ordinateur, sous le titre.
  static const desktopIntros = [
    'Nom, type, lieu et fuseau horaire. Tout est saisi : rien n\'est propre '
        'à un hôpital.',
    'Une liste libre ; les suggestions ne font que faire gagner du temps.',
    'Les lits se créent en série avec un préfixe.',
    'Cinq rôles sont proposés pour commencer. Cochez ce que chacun peut '
        'faire ; renommez ou ajoutez des rôles selon votre organisation.',
    "Le nom, la couleur et le délai d'alarme de chaque niveau.",
    "Vous serez le premier administrateur. Vous pourrez en nommer d'autres.",
  ];
}

/// Introduction d'une étape, en haut du contenu (téléphone et tablette).
class StepIntro extends StatelessWidget {
  const StepIntro({super.key, required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    final intro = WizardCopy.intros[step];
    if (intro == null) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppDimens.space16,
        AppDimens.space16,
        AppDimens.space16,
        step == 3 ? AppDimens.space4 : AppDimens.space0,
      ),
      child: Text(intro, style: context.text.subtitle),
    );
  }
}

/// Contenu d'une étape.
///
/// [wide] : salles en deux panneaux, droits en grille (grand écran).
class StepBody extends StatelessWidget {
  const StepBody({
    super.key,
    required this.step,
    required this.data,
    this.wide = false,
  });

  final int step;
  final RegistrationDraft data;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    Future<void> addRoom() async {
      final bloc = context.read<EstablishmentBloc>();
      final room = await AddRoomSheet.show(
        context,
        name: data.newRoom.name,
        prefix: data.newRoom.prefix,
        beds: data.newRoom.beds,
      );
      if (room == null) return;
      bloc.add(EstablishmentRoomAdded(room.name, room.prefix, room.bedCount));
    }

    return switch (step) {
      0 => StepEstablishment(data: data),
      1 => StepServices(data: data),
      2 =>
        wide
            ? StepRoomsPanes(data: data, onAddRoom: addRoom)
            : StepRooms(data: data, onAddRoom: addRoom),
      3 => wide ? RightsMatrix(data: data) : StepRoles(data: data),
      4 => StepPriorities(data: data),
      _ => StepAccount(data: data),
    };
  }
}
