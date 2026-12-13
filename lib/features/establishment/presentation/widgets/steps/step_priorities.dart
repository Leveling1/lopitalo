import '../registration_editor.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/establishment_bloc.dart';
import '../../../domain/usecases/edit_registration.dart';
import 'package:lopitalo/core/widgets/buttons/edit_delete_actions.dart';
import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/data/tone_swatch.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';
import 'package:lopitalo/core/widgets/buttons/add_link.dart';

/// Étape 5 : niveaux de priorité et rappel des examens urgents.
class StepPriorities extends StatelessWidget {
  const StepPriorities({super.key, required this.data});

  final RegistrationDraft data;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(
          title: 'Niveaux de priorité',
          meta: 'du moins au plus urgent',
        ),
        DividedColumn(
          children: [
            for (final (index, level) in data.levels.indexed)
              ListRow(
                leading: ToneSwatch(tone: level.tone),
                title: level.label,
                subtitle: level.alarm == '0'
                    ? 'Sans alarme'
                    : 'Alarme après ${level.alarm} min',
                trailing: EditDeleteActions(
                  name: level.label,
                  onEdit: () =>
                      RegistrationEditor.level(context, data, index: index),
                  onDelete: () => context.read<EstablishmentBloc>().add(
                    RegistrationEdited(
                      RegistrationField.removeLevel,
                      '',
                      index: index,
                    ),
                  ),
                ),
                onTap: () =>
                    RegistrationEditor.level(context, data, index: index),
              ),
          ],
        ),
        AddLink(
          label: 'Ajouter un niveau',
          onPressed: () => RegistrationEditor.level(context, data),
        ),
        const SizedBox(height: AppDimens.space16),
      ],
    );
  }
}
