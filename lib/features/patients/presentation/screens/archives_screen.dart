import 'package:flutter/material.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/forms/app_chip.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';
import 'package:lopitalo/features/patients/presentation/widgets/patients_builder.dart';

/// Archives : séjours terminés, avec dates, durée et type de sortie.
class ArchivesScreen extends StatelessWidget {
  const ArchivesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PatientsBuilder(
      builder: (context, data) => AppPage(
        topBar: AppTopBar(
          title: data.listTitle == 'Patients' ? 'Archives' : data.listTitle,
          subtitle: '${data.service} · ${data.archiveCount} séjours',
          leading: TopBarLeading.back,
        ),
        body: CenteredContent(
          child: ListView(
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(
                  AppDimens.space16,
                  AppDimens.space16,
                  AppDimens.space16,
                  AppDimens.space4,
                ),
                child: AppInput(
                  placeholder: 'Nom ou n° de dossier',
                  leadingIcon: AppIcons.search,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppDimens.space16,
                  AppDimens.space8,
                  AppDimens.space16,
                  AppDimens.space0,
                ),
                child: ChipWrap(
                  children: [
                    for (var i = 0; i < data.archiveMonths.length; i++)
                      AppChip(label: data.archiveMonths[i], selected: i == 0),
                    const AppChip(label: 'Filtres', icon: AppIcons.filter),
                  ],
                ),
              ),
              SectionHeader(title: data.archiveTitle, meta: data.archiveMeta),
              DividedColumn(
                children: [
                  for (final stay in data.archives) _ArchiveRow(stay: stay),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArchiveRow extends StatelessWidget {
  const _ArchiveRow({required this.stay});

  final ArchivedStay stay;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimens.space16,
        vertical: AppDimens.space14,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(stay.name, style: t.item)),
              const SizedBox(width: AppDimens.space8),
              Text(stay.length, style: t.monoSmall),
            ],
          ),
          const SizedBox(height: AppDimens.space4),
          Text(stay.diagnosis, style: t.subtitle),
          const SizedBox(height: AppDimens.space4),
          Text('${stay.dates} · ${stay.outcome}', style: t.caption),
        ],
      ),
    );
  }
}
