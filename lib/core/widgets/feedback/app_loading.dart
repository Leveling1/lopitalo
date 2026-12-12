import 'package:flutter/material.dart';

import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../buttons/app_button.dart';

/// Chargement en cours (lecture de la base locale, très court).
class AppLoading extends StatelessWidget {
  const AppLoading({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: SizedBox.square(
      dimension: AppDimens.iconXl,
      child: CircularProgressIndicator(
        strokeWidth: AppDimens.borderStrong,
        color: context.palette.brand,
      ),
    ),
  );
}

/// Lecture impossible : message et bouton « Réessayer ».
class AppErrorView extends StatelessWidget {
  const AppErrorView({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppDimens.space24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Les données n\'ont pas pu être lues sur ce téléphone.',
            style: context.text.bodyLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppDimens.space16),
          AppButton(
            label: 'Réessayer',
            style: AppButtonStyle.secondary,
            onPressed: onRetry,
          ),
        ],
      ),
    ),
  );
}
