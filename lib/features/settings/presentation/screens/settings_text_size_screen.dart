import 'package:flutter/material.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/forms/segmented_control.dart';
import 'package:lopitalo/core/widgets/forms/toggles.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';
import 'package:lopitalo/features/settings/presentation/widgets/settings_builder.dart';

/// Taille du texte, avec un aperçu en direct.
class SettingsTextSizeScreen extends StatefulWidget {
  const SettingsTextSizeScreen({super.key});

  @override
  State<SettingsTextSizeScreen> createState() => _SettingsTextSizeState();
}

class _SettingsTextSizeState extends State<SettingsTextSizeScreen> {
  int? _size;
  bool _awake = false;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return SettingsBuilder(
      builder: (context, data) => AppPage(
        topBar: const AppTopBar(
          title: 'Taille du texte',
          leading: TopBarLeading.back,
        ),
        body: CenteredContent(
          child: ListView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimens.space16,
              vertical: AppDimens.space20,
            ),
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(data.previewTitle, style: t.titleLarge),
                    const SizedBox(height: AppDimens.space6),
                    Text(data.previewDetail, style: t.subtitle),
                  ],
                ),
              ),
              const SizedBox(height: AppDimens.space20),
              SegmentedControl(
                labels: data.textSizes,
                selected: _size ?? data.textSize,
                onChanged: (i) => setState(() => _size = i),
              ),
              const SizedBox(height: AppDimens.space20),
              Text(
                "L'application suit aussi le réglage de taille du texte du "
                'téléphone.',
                style: t.subtitle,
              ),
              const SizedBox(height: AppDimens.space20),
              const SectionHeader(title: 'Affichage', padding: EdgeInsets.zero),
              SwitchRow(
                title: "Garder l'écran allumé pendant la garde",
                value: _awake,
                padding: EdgeInsets.zero,
                minHeight: AppDimens.rowMinHeightSmall,
                onChanged: (v) => setState(() => _awake = v),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
