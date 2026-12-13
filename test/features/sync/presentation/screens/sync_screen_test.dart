import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/session/session_cubit.dart';
import 'package:lopitalo/core/session/session_gate.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/features/sync/domain/usecases/get_sync_data.dart';
import 'package:lopitalo/features/sync/presentation/bloc/sync_bloc.dart';
import 'package:lopitalo/features/sync/presentation/screens/sync_screen.dart';
import '../../data/local_engine/sync_test_stack.dart';

class _Gate implements SessionGate {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(() async {
    final loader = FontLoader('Atkinson Hyperlegible Next')
      ..addFont(
        rootBundle.load('assets/fonts/AtkinsonHyperlegibleNext-Variable.ttf'),
      );
    await loader.load();
  });
  late SyncTestStack stack;
  late SyncBloc bloc;
  late SessionCubit session;
  setUp(() async {
    stack = await SyncTestStack.owner();
    bloc = SyncBloc(GetSyncData(stack.repository))..add(const SyncRequested());
    session = SessionCubit(_Gate());
    await bloc.stream.firstWhere((s) => s.data != null);
  });
  tearDown(() async {
    await bloc.close();
    await session.close();
    await stack.dispose();
  });

  for (final direct in [false, true]) {
    testWidgets('retour synchronisation, ouverture directe : $direct', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      final router = GoRouter(
        initialLocation: direct ? AppRoutes.sync : AppRoutes.home,
        routes: [
          GoRoute(
            path: AppRoutes.home,
            builder: (_, _) => const Scaffold(body: Text('Accueil test')),
          ),
          GoRoute(
            path: AppRoutes.settings,
            builder: (_, _) => const Scaffold(body: Text('Paramètres test')),
          ),
          GoRoute(path: AppRoutes.sync, builder: (_, _) => const SyncScreen()),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider.value(value: bloc),
            BlocProvider.value(value: session),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      if (!direct) {
        router.push(AppRoutes.sync);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.bySemanticsLabel('Retour').first);
      await tester.pumpAndSettle();
      expect(
        find.text(direct ? 'Paramètres test' : 'Accueil test'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
