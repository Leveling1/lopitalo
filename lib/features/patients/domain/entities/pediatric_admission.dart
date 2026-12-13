import 'package:equatable/equatable.dart';

/// Informations recueillies à l'admission pédiatrique, toutes facultatives.
class PediatricAdmission extends Equatable {
  const PediatricAdmission({
    this.contactName = '',
    this.gestationalAge = '',
    this.birthWeight = '',
    this.feeding = '',
    this.vaccination = '',
    this.nutrition = '',
  });
  final String contactName;
  final String gestationalAge;
  final String birthWeight;
  final String feeding;
  final String vaccination;
  final String nutrition;

  Map<String, String> get values => {
    'gestational_age': gestationalAge,
    'birth_weight': birthWeight,
    'feeding': feeding,
    'vaccination': vaccination,
    'nutrition': nutrition,
  };
  static const labels = {
    'gestational_age': 'Terme de naissance (SA)',
    'birth_weight': 'Poids de naissance (kg)',
    'feeding': 'Alimentation / allaitement',
    'vaccination': 'Statut vaccinal',
    'nutrition': 'État nutritionnel / observations',
  };
  @override
  bool? get stringify => false;
  @override
  List<Object?> get props => [contactName, ...values.values];
}
