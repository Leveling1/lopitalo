import 'package:flutter_bloc/flutter_bloc.dart';
part 'patients_event.dart';
part 'patients_state.dart';

class PatientsBloc extends Bloc<PatientsEvent, PatientsState> {
  PatientsBloc() : super(PatientsInitial()) {
    // Add your event handlers here
  }
}
