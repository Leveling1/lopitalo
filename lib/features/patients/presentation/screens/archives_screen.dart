import 'package:lopitalo/core/clinical/counted.dart';
import 'package:flutter/material.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/patients/presentation/widgets/archived_patient_row.dart';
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
          subtitle: '${data.service} · ${counted(data.archiveCount, 'séjour')}',
          leading: TopBarLeading.back,
        ),
        body: CenteredContent(
          child: CustomScrollView(
            slivers: [
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(AppDimens.space16),
                  child: AppInput(
                    placeholder: 'Nom ou n° de dossier',
                    leadingIcon: AppIcons.search,
                  ),
                ),
              ),
              SliverList.builder(
                itemCount: data.archives.length,
                itemBuilder: (context, index) =>
                    ArchivedPatientRow(stay: data.archives[index]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
