import 'package:lopitalo/core/widgets/access/access_gate.dart';
import 'package:lopitalo/core/access/app_access.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/charts/stay_timeline.dart';
import 'package:lopitalo/core/widgets/data/app_tag.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/data/priority_tag.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/data/vital_row.dart';
import 'package:lopitalo/core/widgets/feedback/alarm_banner.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';

/// En-tête de la fiche : priorité, âge, médecin, motif et frise du séjour.
class FileHeader extends StatelessWidget {
  const FileHeader({
    super.key,
    required this.file,
    this.showDiagnosis = true,
    this.topPadding = AppDimens.space16,
  });

  final PatientFile file;
  final bool showDiagnosis;
  final double topPadding;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final stay = file.stay;
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppDimens.space16,
        topPadding,
        AppDimens.space16,
        AppDimens.space16,
      ),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: p.line, width: AppDimens.borderThin),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppDimens.space8,
            runSpacing: AppDimens.space8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              PriorityTag(label: file.priority, tone: file.tone),
              for (final tag in file.tags) AppTag(label: tag),
            ],
          ),
          if (showDiagnosis) ...[
            const SizedBox(height: AppDimens.space12),
            Text(file.diagnosis, style: context.text.item),
          ],
          const SizedBox(height: AppDimens.space12),
          if (file.archived)
            Text(
              'Séjour du ${stay.start} au ${stay.end}',
              style: context.text.subtitle,
            )
          else if (!stay.hasTimeline)
            Text(
              'Admis le ${stay.start} · ${stay.todayLabel}\n'
              '${stay.hasPlannedEnd ? 'Sortie prévue ${stay.end}' : 'Sortie prévue non renseignée'}',
              style: context.text.subtitle,
            )
          else
            StayTimeline(
              startLabel: stay.start,
              endLabel: 'Sortie prévue ${stay.end}',
              todayLabel: stay.todayLabel,
              days: stay.days,
              today: stay.today,
              events: [for (final (d, l) in stay.events) StayEvent(d, l)],
            ),
        ],
      ),
    );
  }
}

/// Alarme du patient ; [onSeen] ajoute le bouton « Vu ».
class FileAlarm extends StatelessWidget {
  const FileAlarm({super.key, required this.file, this.onSeen});

  final PatientFile file;
  final VoidCallback? onSeen;

  @override
  Widget build(BuildContext context) => file.archived
      ? const SizedBox.shrink()
      : AlarmBanner(
          tone: file.unseen ? AlarmTone.strong : AlarmTone.soft,
          icon: AppIcons.clock,
          title: file.alarm,
          subtitle: file.alarmDetail,
          trailing: onSeen == null
              ? null
              : AppButton(
                  label: 'Vu',
                  style: AppButtonStyle.secondary,
                  size: AppButtonSize.small,
                  compact: true,
                  onPressed: onSeen,
                ),
        );
}

/// Dernier relevé : constantes et leur interprétation.
class LastReading extends StatelessWidget {
  const LastReading({super.key, required this.file, this.withAuthor = true});

  final PatientFile file;
  final bool withAuthor;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionHeader(
        title: 'Dernier relevé',
        meta: withAuthor
            ? '${file.readingTime} · ${file.readingBy}'
            : file.readingTime,
      ),
      DividedColumn(
        children: [
          for (final v in file.vitals)
            VitalRow(
              label: v.label,
              value: v.value,
              flag: v.flag,
              alert: v.alert,
            ),
        ],
      ),
    ],
  );
}

/// Examens du patient.
class FileExams extends StatelessWidget {
  const FileExams({super.key, required this.file, this.onRequest});

  final PatientFile file;
  final VoidCallback? onRequest;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionHeader(
        title: 'Examens',
        action: onRequest == null ? null : 'Demander',
        onAction: onRequest,
      ),
      DividedColumn(
        children: [
          for (final (name, detail, status) in file.exams)
            ListRow(
              title: name,
              subtitle: detail,
              trailing: AppTag(label: status, style: AppTagStyle.error),
              onTap: context.allows(AppAction.readLab)
                  ? () => context.push(AppRoutes.labExams)
                  : null,
            ),
        ],
      ),
    ],
  );
}
