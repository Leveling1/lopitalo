import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import '../bloc/establishment_bloc.dart';

/// Un champ et son erreur ciblée, affichée sous la saisie.
class RegistrationFieldView extends StatelessWidget {
  const RegistrationFieldView({
    super.key,
    required this.label,
    required this.field,
    required this.builder,
    this.hint,
    this.required = false,
  });
  final String label;
  final String field;
  final Widget Function(bool error) builder;
  final String? hint;
  final bool required;
  @override
  Widget build(BuildContext context) =>
      BlocSelector<EstablishmentBloc, EstablishmentState, String?>(
        selector: (state) => state.fieldErrors[field],
        builder: (context, error) => Semantics(
          liveRegion: true,
          child: AppField(
            label: label,
            required: required,
            hint: error ?? hint,
            error: error != null,
            child: builder(error != null),
          ),
        ),
      );
}
