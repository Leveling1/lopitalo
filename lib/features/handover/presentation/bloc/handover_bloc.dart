import 'package:flutter_bloc/flutter_bloc.dart';
part 'handover_event.dart';
part 'handover_state.dart';

class HandoverBloc extends Bloc<HandoverEvent, HandoverState> {
  HandoverBloc() : super(HandoverInitial()) {
    // Add your event handlers here
  }
}
