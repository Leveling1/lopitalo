import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/features/alerts/presentation/widgets/alerts_builder.dart';

/// Rappel d'examen urgent : plein écran rouge, le temps d'attente en grand.
class AlertReminderScreen extends StatelessWidget {
  const AlertReminderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    final on = p.onPriorityUrgent;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: p.urgent,
        systemNavigationBarColor: p.urgent,
      ),
      child: Material(
        color: p.urgent,
        child: SafeArea(
          child: AlertsBuilder(
            builder: (context, data) => CenteredContent(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppDimens.space20,
                  AppDimens.space48,
                  AppDimens.space20,
                  AppDimens.space20,
                ),
                child: Semantics(
                  liveRegion: true,
                  child: Column(
                    children: [
                      AppIcon(
                        AppIcons.bell,
                        size: AppDimens.reminderIcon,
                        color: on,
                      ),
                      const SizedBox(height: AppDimens.space20),
                      Text(
                        data.reminderKind,
                        textAlign: TextAlign.center,
                        style: t.bodyLarge.copyWith(color: on),
                      ),
                      const SizedBox(height: AppDimens.space12),
                      Text(
                        data.reminderWait,
                        textAlign: TextAlign.center,
                        style: t.alarmBig.copyWith(color: on),
                      ),
                      const SizedBox(height: AppDimens.space8),
                      Text("d'attente", style: t.body.copyWith(color: on)),
                      const SizedBox(height: AppDimens.space28),
                      Text(
                        data.reminderExam,
                        textAlign: TextAlign.center,
                        style: t.headlineMedium.copyWith(color: on),
                      ),
                      const SizedBox(height: AppDimens.space6),
                      Text(
                        data.reminderPlace,
                        textAlign: TextAlign.center,
                        style: t.bodyLarge.copyWith(color: on),
                      ),
                      const SizedBox(height: AppDimens.space12),
                      Text(
                        data.reminderDetail,
                        textAlign: TextAlign.center,
                        style: t.body.copyWith(color: on),
                      ),
                      const Spacer(),
                      AppButton(
                        label: 'Marquer reçu',
                        style: AppButtonStyle.whiteOnUrgent,
                        size: AppButtonSize.large,
                        expand: true,
                        onPressed: () => context.pop(),
                      ),
                      const SizedBox(height: AppDimens.space10),
                      AppButton(
                        label: 'Rappeler dans 10 min',
                        style: AppButtonStyle.ghostOnDark,
                        size: AppButtonSize.large,
                        expand: true,
                        onPressed: () => context.pop(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
