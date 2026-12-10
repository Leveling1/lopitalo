import 'package:flutter_bloc/flutter_bloc.dart';
part 'vitals_event.dart';
part 'vitals_state.dart';

class VitalsBloc extends Bloc<VitalsEvent, VitalsState> {
  VitalsBloc() : super(VitalsInitial()) {
    // Add your event handlers here
  }
}
