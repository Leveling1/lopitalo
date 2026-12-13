import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/features/sync/domain/usecases/get_sync_data.dart';
import 'package:lopitalo/features/sync/presentation/bloc/sync_bloc.dart';
import 'package:lopitalo/features/sync/presentation/screens/sync_conflict_screen.dart';
import '../../data/local_engine/sync_test_stack.dart';

void main() {
  late SyncTestStack stack;
  late SyncBloc bloc;
  setUp(() async {
    stack = await SyncTestStack.owner();
    bloc = SyncBloc(GetSyncData(stack.repository));
    bloc.add(const SyncRequested());
    await bloc.stream.firstWhere((s) => s.data != null);
  });
  tearDown(() async {
    await bloc.close();
    await stack.dispose();
  });
  testWidgets('aucun conflit : écran vide sûr et validation désactivée', (
    tester,
  ) async {
    await tester.pumpWidget(
      BlocProvider.value(
        value: bloc,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const SyncConflictScreen(),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Aucune version à revoir'), findsNWidgets(2));
    expect(tester.widget<AppButton>(find.byType(AppButton)).onPressed, isNull);
    expect(tester.takeException(), isNull);
    bloc.add(const ConflictVersionSelected(9));
    await tester.pump();
    expect(bloc.state.selectedVersion, 0);
  });
}
