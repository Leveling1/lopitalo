import 'package:flutter/material.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/data/app_tag.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/vitals/domain/entities/vitals_data.dart';
import 'package:lopitalo/features/vitals/presentation/widgets/vitals_builder.dart';

/// Historique des relevés, du plus récent au plus ancien, avec leur auteur.
class VitalsHistoryScreen extends StatelessWidget {
  const VitalsHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return VitalsBuilder(
      builder: (context, data) => AppPage(
        topBar: AppTopBar(
          title: 'Historique des relevés',
          subtitle: '${data.patient} · ${data.readingCount} relevés',
          leading: TopBarLeading.back,
        ),
        body: CenteredContent(
          child: ListView(
            children: [
              const SectionHeader(
                title: "Aujourd'hui",
                meta: 'température · tension · pouls · SpO₂',
              ),
              for (final e in data.history) _EntryRow(entry: e),
            ],
          ),
        ),
      ),
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({required this.entry});

  final ReadingEntry entry;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: context.palette.line,
            width: AppDimens.borderThin,
          ),
        ),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimens.space16,
        vertical: AppDimens.space14,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(entry.time, style: t.mono)),
              Text(entry.author, style: t.subtitle),
            ],
          ),
          const SizedBox(height: AppDimens.space6),
          Wrap(
            spacing: AppDimens.space6,
            runSpacing: AppDimens.space6,
            children: [
              for (final (value, alert) in entry.values)
                AppTag(
                  label: value,
                  mono: true,
                  style: alert ? AppTagStyle.error : AppTagStyle.tinted,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
