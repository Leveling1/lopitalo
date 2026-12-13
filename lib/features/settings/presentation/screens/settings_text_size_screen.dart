import 'package:flutter/material.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/settings_bloc.dart';
import '../../domain/entities/settings_data.dart';
import '../widgets/settings_feedback.dart';
import 'package:lopitalo/core/widgets/forms/segmented_control.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';
import 'package:lopitalo/features/settings/presentation/widgets/settings_builder.dart';

/// Taille du texte, avec un aperçu en direct.
class SettingsTextSizeScreen extends StatelessWidget {
  const SettingsTextSizeScreen({super.key});
  @override
  Widget build(BuildContext context) => SettingsBuilder(
    builder: (context, data) => AppPage(
      topBar: const AppTopBar(
        title: 'Taille du texte',
        leading: TopBarLeading.back,
      ),
      body: CenteredContent(
        child: ListView(
          padding: const EdgeInsets.all(AppDimens.space16),
          children: [
            const SettingsFeedback(),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    SettingsData.previewTitle,
                    style: context.text.titleLarge,
                  ),
                  Text(
                    SettingsData.previewDetail,
                    style: context.text.subtitle,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimens.space20),
            SegmentedControl(
              labels: SettingsData.textSizes,
              selected: data.textSize,
              onChanged: (size) => context.read<SettingsBloc>().add(
                SettingsTextSizeChanged(size),
              ),
            ),
            const SizedBox(height: AppDimens.space20),
            Text(
              "Ce réglage reste sur cet appareil. La taille du texte du téléphone est aussi respectée.",
              style: context.text.subtitle,
            ),
          ],
        ),
      ),
    ),
  );
}
