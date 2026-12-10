import 'package:flutter_bloc/flutter_bloc.dart';
part 'sync_event.dart';
part 'sync_state.dart';

class SyncBloc extends Bloc<SyncEvent, SyncState> {
  SyncBloc() : super(SyncInitial()) {
    // Add your event handlers here
  }
}
