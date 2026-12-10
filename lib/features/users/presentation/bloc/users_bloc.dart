import 'package:flutter_bloc/flutter_bloc.dart';
part 'users_event.dart';
part 'users_state.dart';

class UsersBloc extends Bloc<UsersEvent, UsersState> {
  UsersBloc() : super(UsersInitial()) {
    // Add your event handlers here
  }
}
