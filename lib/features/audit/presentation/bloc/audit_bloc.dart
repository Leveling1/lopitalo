import 'package:flutter_bloc/flutter_bloc.dart';
part 'audit_event.dart';
part 'audit_state.dart';

class AuditBloc extends Bloc<AuditEvent, AuditState> {
  AuditBloc() : super(AuditInitial()) {
    // Add your event handlers here
  }
}
