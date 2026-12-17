import 'package:flutter/material.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/layout/app_layout.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import '../widgets/about_content.dart';

/// « À propos » : ce que chacun doit savoir sur la sécurité. Ouvert à toute
/// personne connectée, sans lecture de la base.
class SettingsAboutScreen extends StatelessWidget {
  const SettingsAboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final phone = AppLayout.of(context).isPhone;
    return AppPage(
      topBar: const AppTopBar(title: 'À propos', leading: TopBarLeading.back),
      body: CenteredContent(
        maxWidth: phone
            ? AppDimens.readableMaxWidth
            : AppDimens.securityGridMaxWidth,
        child: AboutContent(columns: phone ? 1 : 2),
      ),
    );
  }
}
