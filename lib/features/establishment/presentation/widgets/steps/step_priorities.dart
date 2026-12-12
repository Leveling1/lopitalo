import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/data/tone_swatch.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';
import 'package:lopitalo/core/widgets/buttons/add_link.dart';

/// Étape 5 : niveaux de priorité et rappel des examens urgents.
class StepPriorities extends StatelessWidget {
  const StepPriorities({super.key, required this.data});

  final RegistrationDraft data;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(
          title: 'Niveaux de priorité',
          meta: 'du moins au plus urgent',
        ),
        DividedColumn(
          children: [
            for (final level in data.levels)
              ListRow(
                leading: ToneSwatch(tone: level.tone),
                title: level.label,
                subtitle: level.alarm,
                chevron: true,
                onTap: () {},
              ),
          ],
        ),
        const AddLink(label: 'Ajouter un niveau'),
        const SectionHeader(title: 'Examens urgents'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppDimens.space16),
          child: AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(data.labReminder, style: t.item),
                Text(data.labReminderDetail, style: t.subtitle),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppDimens.space16),
      ],
    );
  }
}
