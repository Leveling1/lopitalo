import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/data/app_table.dart';
import 'package:lopitalo/core/widgets/data/key_value_list.dart';
import 'package:lopitalo/core/widgets/data/priority_tag.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';
import 'package:lopitalo/features/audit/domain/entities/audit_data.dart';

/// Modification : ancienne valeur barrée, nouvelle valeur en gras.
class ChangeLine extends StatelessWidget {
  const ChangeLine({
    super.key,
    required this.change,
    this.newValue,
    this.large = false,
  });

  final (String, String) change;

  /// Plus grand (détail d'une action).
  final bool large;

  /// Remplace le texte de la nouvelle valeur (par exemple une étiquette).
  final Widget? newValue;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final p = context.palette;
    return Semantics(
      label: '${change.$1} remplacé par ${change.$2}',
      excludeSemantics: true,
      child: Wrap(
        spacing: AppDimens.space8,
        runSpacing: AppDimens.space4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            change.$1,
            style: (large ? t.changeLarge : t.subtitle).copyWith(
              decoration: TextDecoration.lineThrough,
              decorationThickness: AppDimens.strikeThickness,
              decorationColor: p.inkSecondary,
            ),
          ),
          AppIcon(
            AppIcons.chevronRight,
            size: AppDimens.iconSm,
            color: p.inkSecondary,
          ),
          newValue ?? Text(change.$2, style: t.subtitleStrong),
        ],
      ),
    );
  }
}

/// Jour du journal (« JEUDI 12 JANVIER »).
class DayLabel extends StatelessWidget {
  const DayLabel(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppDimens.space16,
      AppDimens.space16,
      AppDimens.space16,
      AppDimens.space6,
    ),
    child: Text(label.toUpperCase(), style: context.text.dayHeader),
  );
}

/// Action du journal : heure, texte, modification éventuelle, auteur.
class EventRow extends StatelessWidget {
  const EventRow({super.key, required this.event, this.highlighted = false});

  final AuditEvent event;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final p = context.palette;
    return Container(
      color: highlighted ? p.surfaceTint : null,
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimens.space16,
        vertical: AppDimens.space12,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: AppDimens.eventTimeWidth,
            child: Padding(
              padding: const EdgeInsets.only(top: AppDimens.space2),
              child: Text(event.time, style: t.monoSmall),
            ),
          ),
          const SizedBox(width: AppDimens.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      for (final (s, bold) in event.text)
                        TextSpan(text: s, style: bold ? t.tableCellBold : null),
                    ],
                  ),
                  style: t.tableCell,
                ),
                if (event.change != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppDimens.space6),
                    child: ChangeLine(change: event.change!),
                  ),
                if (event.detail != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppDimens.space6),
                    child: Text(
                      event.detail!,
                      style: t.subtitle.copyWith(color: p.ink),
                    ),
                  ),
                Text(event.by, style: t.caption),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Liste d'actions séparées par un trait fin.
class EventList extends StatelessWidget {
  const EventList({super.key, required this.events, this.highlightedTime});

  final List<AuditEvent> events;
  final String? highlightedTime;

  @override
  Widget build(BuildContext context) {
    final line = context.palette.line;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, e) in events.indexed) ...[
          if (i > 0) Container(height: AppDimens.borderThin, color: line),
          EventRow(event: e, highlighted: e.time == highlightedTime),
        ],
      ],
    );
  }
}

/// Détail d'une action : avant/après, auteur, appareil, heure de réception.
class AuditDetail extends StatelessWidget {
  const AuditDetail({super.key, required this.data});

  final AuditData data;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return ListView(
      padding: const EdgeInsets.all(AppDimens.space24),
      children: [
        Text(data.selectedTitle, style: t.headlineSmall),
        const SizedBox(height: AppDimens.space18),
        AppCard(
          style: AppCardStyle.outlined,
          child: ChangeLine(
            large: true,
            change: data.selectedChange,
            newValue: PriorityTag(
              label: data.selectedChange.$2,
              tone: PriorityTone.urgent,
            ),
          ),
        ),
        const SizedBox(height: AppDimens.space18),
        KeyValueList(
          items: [
            for (final (k, v, mono) in data.selectedFacts)
              KeyValue(k, v, mono: mono),
          ],
        ),
        const SizedBox(height: AppDimens.space18),
        Text(data.selectedNote, style: t.caption),
      ],
    );
  }
}

/// Journal complet en tableau (ordinateur).
class AuditTable extends StatelessWidget {
  const AuditTable({super.key, required this.events, this.highlightedTime});

  final List<AuditEvent> events;
  final String? highlightedTime;

  @override
  Widget build(BuildContext context) => AppTable(
    columns: const [
      AppTableColumn('Heure'),
      AppTableColumn('Par', flex: 1.3),
      AppTableColumn('Action', flex: 1.3),
      AppTableColumn('Dossier', flex: 1.3),
      AppTableColumn('Détail', flex: 1.5),
    ],
    rows: [
      for (final e in events)
        AppTableRow(
          [
            AppTableText(e.time, mono: true),
            AppTableText(e.author ?? '', bold: true, secondary: e.authorRole),
            AppTableText(e.action ?? ''),
            AppTableText(e.record ?? ''),
            if (e.change != null)
              ChangeLine(change: e.change!)
            else
              AppTableText(e.detail ?? ''),
          ],
          highlighted: e.time == highlightedTime,
          onTap: () {},
        ),
    ],
  );
}
