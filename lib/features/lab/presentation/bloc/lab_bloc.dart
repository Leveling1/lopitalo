import 'package:flutter_bloc/flutter_bloc.dart';
part 'lab_event.dart';
part 'lab_state.dart';

class LabBloc extends Bloc<LabEvent, LabState> {
  LabBloc() : super(LabInitial()) {
    // Add your event handlers here
  }
}
