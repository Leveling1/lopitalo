import 'package:flutter_bloc/flutter_bloc.dart';
import 'establishment_event.dart';
import 'establishment_state.dart';

class EstablishmentBloc extends Bloc<EstablishmentEvent, EstablishmentState> {
  EstablishmentBloc() : super(EstablishmentInitial()) {
    // Add your event handlers here
  }
}
