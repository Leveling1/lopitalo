import 'package:flutter/material.dart';
import 'package:lopitalo/features/alerts/presentation/bloc/alerts_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/access/app_access.dart';
import 'package:lopitalo/core/widgets/access/access_gate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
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
    return AppPage(
      background: p.urgent,
      body: AlertsBuilder(
        builder: (context, data) {
          final r = data.examReminder;
          final bloc = context.read<AlertsBloc>();
          return BlocListener<AlertsBloc, AlertsState>(
            listenWhen: (a, b) => a.actionStatus != b.actionStatus,
            listener: (context, state) {
              if (state.actionStatus == LoadStatus.success) {
                context.pop();
              } else if (state.actionStatus == LoadStatus.failure) {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(content: Text(state.actionFailure?.message ?? '')),
                  );
              }
            },
            child: CenteredContent(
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
                        r?.kind ?? 'Aucun examen urgent en attente',
                        textAlign: TextAlign.center,
                        style: t.bodyLarge.copyWith(color: on),
                      ),
                      const SizedBox(height: AppDimens.space12),
                      Text(
                        r?.wait ?? '—',
                        textAlign: TextAlign.center,
                        style: t.alarmBig.copyWith(color: on),
                      ),
                      const SizedBox(height: AppDimens.space8),
                      Text("d'attente", style: t.body.copyWith(color: on)),
                      const SizedBox(height: AppDimens.space28),
                      Text(
                        r?.exam ?? '',
                        textAlign: TextAlign.center,
                        style: t.headlineMedium.copyWith(color: on),
                      ),
                      const SizedBox(height: AppDimens.space6),
                      Text(
                        r?.place ?? '',
                        textAlign: TextAlign.center,
                        style: t.bodyLarge.copyWith(color: on),
                      ),
                      const SizedBox(height: AppDimens.space12),
                      Text(
                        r?.detail ?? '',
                        textAlign: TextAlign.center,
                        style: t.body.copyWith(color: on),
                      ),
                      const Spacer(),
                      AccessGate(
                        action: AppAction.enterLabResult,
                        child: Padding(
                          padding: const EdgeInsets.only(
                            bottom: AppDimens.space10,
                          ),
                          child: AppButton(
                            label: 'Marquer reçu',
                            style: AppButtonStyle.whiteOnUrgent,
                            size: AppButtonSize.large,
                            expand: true,
                            onPressed: r == null
                                ? () => context.pop()
                                : () => bloc.add(AlertExamReceived(r)),
                          ),
                        ),
                      ),
                      AppButton(
                        label: 'Rappeler dans 10 min',
                        style: AppButtonStyle.ghostOnDark,
                        size: AppButtonSize.large,
                        expand: true,
                        onPressed: r == null
                            ? () => context.pop()
                            : () => bloc.add(AlertSnoozed(r.alertId)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
