import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:lopitalo/features/settings/presentation/widgets/settings_text_scale.dart';
import '../../settings_test_stack.dart';

class _SystemScaler extends TextScaler {
  const _SystemScaler();
  @override
  double scale(double fontSize) => fontSize * (fontSize < 20 ? 1.6 : 1.2);
  @override
  double get textScaleFactor => 1.4;
}

void main() {
  testWidgets(
    'la préférence conserve la mise à l’échelle non linéaire du téléphone',
    (tester) async {
      final stack = (await tester.runAsync(SettingsTestStack.create))!;
      final bloc = (await tester.runAsync(() async {
        final bloc = stack.bloc();
        await stack.source.setTextSize(2);
        final loaded = bloc.stream.firstWhere(
          (s) => s.status == LoadStatus.success,
        );
        bloc.add(const SettingsRequested());
        await loaded.timeout(const Duration(seconds: 5));
        return bloc;
      }))!;
      TextScaler? scaler;
      await tester.pumpWidget(
        BlocProvider.value(
          value: bloc,
          child: MediaQuery(
            data: const MediaQueryData(textScaler: _SystemScaler()),
            child: SettingsTextScale(
              child: Builder(
                builder: (context) {
                  scaler = MediaQuery.textScalerOf(context);
                  return const SizedBox();
                },
              ),
            ),
          ),
        ),
      );
      expect(scaler!.scale(10), closeTo(20.8, 0.001));
      expect(scaler!.scale(30), closeTo(46.8, 0.001));
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(() async {
        await bloc.close();
        await stack.dispose();
      });
    },
  );
}
