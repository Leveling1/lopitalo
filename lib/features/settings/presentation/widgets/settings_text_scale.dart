import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/settings_data.dart';
import '../bloc/settings_bloc.dart';

/// Ajoute la préférence locale sans écraser le réglage d'accessibilité système.
class SettingsTextScale extends StatelessWidget {
  const SettingsTextScale({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) =>
      BlocSelector<SettingsBloc, SettingsState, int>(
        selector: (state) => state.data?.textSize ?? 0,
        builder: (context, size) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: _SettingsTextScaler(
              MediaQuery.textScalerOf(context),
              SettingsData.textScales[size],
            ),
          ),
          child: child,
        ),
      );
}

class _SettingsTextScaler extends TextScaler {
  const _SettingsTextScaler(this.system, this.factor);
  final TextScaler system;
  final double factor;
  @override
  double scale(double fontSize) => system.scale(fontSize) * factor;
  @override
  double get textScaleFactor => scale(1);
}
