import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/buttons/app_icon_button.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/features/sync/presentation/widgets/viewfinder.dart';

/// Scanner le code d'un collègue : plein écran caméra, une seule consigne.
class SyncScanScreen extends StatelessWidget {
  const SyncScanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Material(
        color: p.camera,
        child: SafeArea(
          child: Stack(
            alignment: Alignment.center,
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Visez le code du collègue',
                    style: t.item.copyWith(color: p.onDark),
                  ),
                  const SizedBox(height: AppDimens.space24),
                  // Démo : toucher le cadre simule la lecture du code.
                  GestureDetector(
                    onTap: () =>
                        context.pushReplacement(AppRoutes.syncExchange),
                    child: const Viewfinder(),
                  ),
                  const SizedBox(height: AppDimens.space24),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimens.space32,
                    ),
                    child: Text(
                      'Le téléphone vibre quand le code est lu',
                      style: t.subtitle.copyWith(color: p.onDarkMuted),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
              Positioned(
                top: AppDimens.space8,
                left: AppDimens.space8,
                child: AppIconButton(
                  icon: AppIcons.close,
                  label: 'Fermer',
                  color: p.onDark,
                  onPressed: () => context.pop(),
                ),
              ),
              Positioned(
                bottom: AppDimens.cameraBottom,
                child: AppButton(
                  label: 'Lampe',
                  icon: AppIcons.lab,
                  style: AppButtonStyle.ghostOnDark,
                  onPressed: () {},
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
