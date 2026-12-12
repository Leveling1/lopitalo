import 'package:equatable/equatable.dart';
import 'package:lopitalo/features/establishment/domain/entities/establishment_setup.dart';

/// Point de départ de l'assistant d'inscription : un modèle d'établissement
/// (docs/architecture-modulaire.md §4). On ne part jamais de zéro.
class RegistrationTemplate extends Equatable {
  const RegistrationTemplate({
    required this.code,
    required this.initial,
    required this.types,
    required this.serviceSuggestions,
  });

  /// Code du modèle (`modele-hgr-4-services`).
  final String code;

  /// Valeurs proposées au départ : rôles, priorités, rappel du labo…
  final EstablishmentSetup initial;

  /// Types d'établissement proposés.
  final List<String> types;

  /// Services proposés d'un appui.
  final List<ServiceSetup> serviceSuggestions;

  @override
  List<Object?> get props => [code, initial, types, serviceSuggestions];
}
