import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/sync_bloc.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/forms/toggles.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/layout/form_footer.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';
import 'package:lopitalo/features/sync/domain/entities/sync_data.dart';
import 'package:lopitalo/features/sync/presentation/widgets/sync_builder.dart';

/// Deux versions d'une même information modifiée hors ligne.
class SyncConflictScreen extends StatelessWidget {
  const SyncConflictScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return BlocBuilder<SyncBloc, SyncState>(
      builder: (context, state) => SyncBuilder(
        builder: (context, data) => AppPage(
          topBar: AppTopBar(
            title: 'Deux versions',
            subtitle: data.conflictSubject,
            leading: TopBarLeading.back,
          ),
          footer: FormFooter(
            children: [
              AppButton(
                isLoading: state.busy,
                label: data.versions.isEmpty
                    ? 'Aucune version à revoir'
                    : 'Garder ${data.versions[state.selectedVersion].value}',
                onPressed: state.busy || data.versions.isEmpty
                    ? null
                    : () => context.read<SyncBloc>().add(
                        const SyncConflictResolved(),
                      ),
              ),
            ],
          ),
          body: CenteredContent(
            child: ListView(
              padding: const EdgeInsets.all(AppDimens.space16),
              children: [
                Text(data.conflictIntro, style: t.subtitle),
                if (state.message.isNotEmpty)
                  Text(state.message, style: t.subtitleInk),
                const SizedBox(height: AppDimens.space14),
                Row(
                  children: [
                    for (final (i, v) in data.versions.indexed) ...[
                      if (i > 0) const SizedBox(width: AppDimens.space10),
                      Expanded(
                        child: _Version(
                          version: v,
                          selected: i == state.selectedVersion,
                          onTap: () => context.read<SyncBloc>().add(
                            ConflictVersionSelected(i),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppDimens.space14),
                AppCard(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppIcon(AppIcons.info, color: context.palette.ink),
                      const SizedBox(width: AppDimens.space8),
                      Expanded(
                        child: Text(data.conflictNote, style: t.subtitleInk),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Version extends StatelessWidget {
  const _Version({
    required this.version,
    required this.selected,
    required this.onTap,
  });

  final ConflictVersion version;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return AppCard(
      style: AppCardStyle.outlined,
      emphasis: selected ? AppCardEmphasis.selected : AppCardEmphasis.none,
      padding: const EdgeInsets.all(AppDimens.space14),
      onTap: onTap,
      semanticLabel: '${version.origin} : ${version.value}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(version.origin, style: t.caption),
          const SizedBox(height: AppDimens.space6),
          Text(version.value, style: t.titleLarge),
          const SizedBox(height: AppDimens.space6),
          Text(version.author, style: t.subtitle),
          const SizedBox(height: AppDimens.space12),
          AppRadio(selected: selected),
        ],
      ),
    );
  }
}
