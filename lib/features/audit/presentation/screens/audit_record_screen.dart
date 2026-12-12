import 'package:flutter/material.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/audit/presentation/widgets/audit_builder.dart';
import 'package:lopitalo/features/audit/presentation/widgets/audit_parts.dart';

/// Historique d'un dossier, ouvert depuis la fiche patient.
class AuditRecordScreen extends StatelessWidget {
  const AuditRecordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AuditBuilder(
      builder: (context, data) => AppPage(
        topBar: AppTopBar(
          title: 'Historique du dossier',
          subtitle: data.patient,
          leading: TopBarLeading.back,
        ),
        body: CenteredContent(
          child: ListView(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppDimens.space16,
                  AppDimens.space16,
                  AppDimens.space16,
                  AppDimens.space0,
                ),
                child: Text(data.recordIntro, style: context.text.subtitle),
              ),
              const DayLabel("Aujourd'hui"),
              EventList(events: data.recordEvents),
            ],
          ),
        ),
      ),
    );
  }
}
