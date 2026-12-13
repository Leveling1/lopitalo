import 'package:lopitalo/core/errors/failure.dart';

/// Erreurs associées aux champs du formulaire, sans dépendance à l’interface.
class RegistrationValidation extends Failure {
  const RegistrationValidation(this.errors, {this.step});
  final Map<String, String> errors;
  final int? step;
  @override
  String get message => errors.values.join('\n');
  @override
  List<Object?> get props => [errors, step];
}
