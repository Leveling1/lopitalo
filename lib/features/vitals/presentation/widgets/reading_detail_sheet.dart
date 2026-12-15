import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/access/app_access.dart';
import 'package:lopitalo/core/widgets/access/access_gate.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import '../bloc/vitals_bloc.dart';
import 'reading_edit_sheet.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/overlays/app_sheet.dart';
import '../../domain/entities/vitals_data.dart';

/// Toutes les mesures du relevé, identifiées par leur nom et leur unité.
class ReadingDetailSheet extends StatelessWidget {
  const ReadingDetailSheet({super.key, required this.entry});
  final ReadingEntry entry;

  static Future<void> show(BuildContext context, ReadingEntry entry) async {
    final bloc = context.read<VitalsBloc>();
    final edit = await showAppSheet<bool>(
      context: context,
      builder: (_) => ReadingDetailSheet(entry: entry),
    );
    if (edit == true && context.mounted && !bloc.isClosed) {
      await ReadingEditSheet.show(context, entry);
    }
  }

  @override
  Widget build(BuildContext context) => AppSheet(
    children: [
      Text('Relevé du ${entry.time}', style: context.text.titleLarge),
      Text(entry.author, style: context.text.subtitle),
      for (final (label, value, flag, alert) in entry.details)
        ListRow(
          title: label,
          subtitle: flag.isEmpty ? null : flag,
          subtitleWidget: Text(
            value,
            style: context.text.mono.copyWith(
              color: alert ? context.palette.urgent : context.palette.ink,
            ),
          ),
        ),
      if (entry.canEdit)
        AccessGate(
          action: AppAction.recordVitals,
          child: AppButton(
            label: 'Modifier le relevé',
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ),
      AppButton(
        label: 'Fermer',
        style: AppButtonStyle.secondary,
        onPressed: () => Navigator.of(context).pop(),
      ),
    ],
  );
}
