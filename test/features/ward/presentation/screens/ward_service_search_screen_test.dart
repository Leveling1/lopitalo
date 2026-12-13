import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/session/session_cubit.dart';
import 'package:lopitalo/core/session/session_gate.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_icon_button.dart';
import 'package:lopitalo/features/ward/data/repositories/ward_repository_impl.dart';
import 'package:lopitalo/features/ward/domain/usecases/manage_ward_rooms.dart';
import 'package:lopitalo/features/ward/domain/usecases/ward_usecases.dart';
import 'package:lopitalo/features/ward/presentation/bloc/ward_bloc.dart';
import 'package:lopitalo/features/ward/presentation/screens/ward_services_screen.dart';
import 'package:lopitalo/features/ward/presentation/screens/ward_service_search_screen.dart';

import '../../../../support/clinic_stack.dart';
import '../../ward_test_stack.dart';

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
  late ClinicStack stack;
  late WardBloc bloc;
  late SessionCubit session;
  setUp(() async {
    stack = await ClinicStack.create();
    final repository = WardRepositoryImpl(wardSource(stack));
    bloc = WardBloc(
      getWardPlan: GetWardPlan(repository, stack.current),
      selectBed: SelectWardBed(repository, stack.current),
      selectService: SelectWardService(repository, stack.current),
      markSeen: MarkBedSeen(repository, stack.current),
      changeBed: ChangeBed(repository, stack.current),
      setAvailable: SetBedAvailable(repository, stack.current),
      addRoom: AddWardRoom(repository, stack.current),
      updateRoom: UpdateWardRoom(repository, stack.current),
      deleteRoom: DeleteWardRoom(repository, stack.current),
    );
    session = SessionCubit(_Gate());
    bloc.add(const WardRequested());
    await bloc.stream.firstWhere(
      (state) =>
          state.status == LoadStatus.success &&
          state.visibleServices.isNotEmpty,
    );
  });
  tearDown(() async {
    await bloc.close();
    await session.close();
    await stack.dispose();
  });
  testWidgets('ouvre le service trouvé une seule fois', (tester) async {
    final name = bloc.state.visibleServices.first.name;
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const WardServicesScreen()),
        GoRoute(
          path: AppRoutes.ward,
          builder: (_, _) => const Scaffold(body: Text('Plan ouvert')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: bloc),
          BlocProvider.value(value: session),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byWidgetPredicate(
        (w) => w is AppIconButton && w.label == 'Rechercher',
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 350)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(WardServiceSearchScreen), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'absent');
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 350)),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Aucun service ne correspond à votre recherche.'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField), name.toUpperCase());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 350)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(name).last);
    await tester.runAsync(() async {
      if (bloc.state.serviceStatus != LoadStatus.success) {
        await bloc.stream.firstWhere(
          (state) => state.serviceStatus == LoadStatus.success,
        );
      }
    });
    await tester.pumpAndSettle();
    expect(find.text('Plan ouvert'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.byType(WardServicesScreen), findsOneWidget);
    expect(find.byType(WardServiceSearchScreen), findsNothing);
    expect(router.canPop(), isFalse);
    expect(tester.takeException(), isNull);
  });
}
