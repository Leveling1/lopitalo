import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/features/patients/presentation/bloc/admission_bloc.dart';
import '../../patients_test_stack.dart';

void main() {
  late AdmissionBloc bloc;
  setUp(() => bloc = AdmissionBloc());
  tearDown(() => bloc.close());

  test('reste sur identité en cas de champ obligatoire manquant', () async {
    bloc.add(AdmissionNext(fakeAdmission(age: ''), step: 0));
    final state = await bloc.stream.firstWhere((s) => s.failure != null);
    expect(state.step, 0);
  });
  test('valide chaque étape et permet de revenir', () async {
    bloc.add(AdmissionNext(fakeAdmission(), step: 0));
    await bloc.stream.firstWhere((s) => s.step == 1);
    bloc.add(AdmissionNext(fakeAdmission(reason: ''), step: 1));
    expect((await bloc.stream.firstWhere((s) => s.failure != null)).step, 1);
    bloc.add(AdmissionNext(fakeAdmission(), step: 1));
    await bloc.stream.firstWhere((s) => s.step == 2);
    bloc.add(const AdmissionBack());
    expect((await bloc.stream.firstWhere((s) => s.step == 1)).failure, isNull);
  });
  test('deux clics rapides ne sautent pas une étape', () async {
    bloc.add(AdmissionNext(fakeAdmission(), step: 0));
    bloc.add(AdmissionNext(fakeAdmission(), step: 0));
    await bloc.stream.firstWhere((s) => s.step == 1);
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.step, 1);
  });
}
