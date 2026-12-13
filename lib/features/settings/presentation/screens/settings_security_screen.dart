import 'package:flutter/material.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import '../widgets/settings_builder.dart';

class SettingsSecurityScreen extends StatelessWidget {
  const SettingsSecurityScreen({super.key, this.deviceLock = false});
  final bool deviceLock;
  @override
  Widget build(BuildContext context) => SettingsBuilder(
    builder: (context, data) => AppPage(
      topBar: AppTopBar(
        title: deviceLock ? 'Verrou du téléphone' : 'Réglages de sécurité',
        leading: TopBarLeading.back,
      ),
      body: CenteredContent(
        child: ListView(
          padding: const EdgeInsets.all(AppDimens.space16),
          children: [
            if (deviceLock)
              Text(
                "L'application utilise le verrou du téléphone : code, schéma, empreinte ou visage. Configurez-le dans les paramètres du téléphone.",
                style: context.text.body,
              ),
            if (!deviceLock && !data.canManageSettings)
              Text(
                'Accès réservé aux personnes qui gèrent les paramètres.',
                style: context.text.subtitle,
              ),
            if (!deviceLock)
              for (final entry in data.securitySettings.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppDimens.space16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(entry.key, style: context.text.item),
                      Text(entry.value, style: context.text.subtitle),
                    ],
                  ),
                ),
          ],
        ),
      ),
    ),
  );
}
