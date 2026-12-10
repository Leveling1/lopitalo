import 'package:flutter_bloc/flutter_bloc.dart';
part 'ward_event.dart';
part 'ward_state.dart';

class WardBloc extends Bloc<WardEvent, WardState> {
  WardBloc() : super(WardInitial()) {
    // Add your event handlers here
  }
}
