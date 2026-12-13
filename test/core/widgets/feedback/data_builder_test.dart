import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/feedback/app_loading.dart';
import 'package:lopitalo/core/widgets/feedback/data_builder.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';

class _DataCubit extends Cubit<String> {
  _DataCubit() : super('loading');
}

void main() {
  for (final width in [390.0, 820.0, 1440.0]) {
    testWidgets('chargement, erreur et nouvelle tentative à $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final cubit = _DataCubit();
      addTearDown(cubit.close);
      await tester.pumpWidget(_app(cubit));

      expect(find.byType(AppLoading), findsOneWidget);
      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.byType(AppStatusBar), findsOneWidget);

      cubit.emit('error');
      await tester.pump();
      final errorContext = tester.element(find.byType(AppErrorView));
      expect(Scaffold.maybeOf(errorContext), isNotNull);
      final text = tester.widget<Text>(find.text(_errorMessage));
      expect(
        text.style?.decoration ??
            DefaultTextStyle.of(errorContext).style.decoration,
        TextDecoration.none,
      );

      await tester.tap(find.text('Réessayer'));
      await tester.pump();
      expect(find.byType(AppLoading), findsOneWidget);

      cubit.emit('ready');
      await tester.pump();
      expect(find.text('Données fictives'), findsOneWidget);
      expect(find.byType(AppPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('préserve la page existante pendant une erreur', (tester) async {
    final cubit = _DataCubit()..emit('error');
    addTearDown(cubit.close);
    await tester.pumpWidget(_app(cubit, existingPage: true));

    expect(find.byType(AppErrorView), findsOneWidget);
    expect(find.byType(AppPage), findsOneWidget);
    expect(find.byType(Scaffold), findsOneWidget);
    expect(find.text('Page existante'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('une coque Scaffold ne remplace pas la page', (tester) async {
    final cubit = _DataCubit()..emit('error');
    addTearDown(cubit.close);
    await tester.pumpWidget(_app(cubit, shell: true));

    expect(find.byType(AppPage), findsOneWidget);
    expect(find.byType(AppStatusBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

const _errorMessage = 'Les données n\'ont pas pu être lues sur ce téléphone.';

Widget _app(_DataCubit cubit, {bool existingPage = false, bool shell = false}) {
  final builder = DataBuilder<_DataCubit, String, String>(
    select: (state) => state == 'ready' ? state : null,
    failed: (state) => state == 'error',
    onRetry: (_) => cubit.emit('loading'),
    builder: (_, _) => const AppPage(body: Text('Données fictives')),
  );
  return BlocProvider.value(
    value: cubit,
    child: MaterialApp(
      theme: AppTheme.light,
      home: existingPage
          ? AppPage(
              topBar: const AppTopBar(title: 'Page existante'),
              body: builder,
            )
          : shell
          ? Scaffold(body: builder)
          : builder,
    ),
  );
}
