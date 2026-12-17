import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/data/establishment_banner.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/forms/otp_field.dart';
import 'package:lopitalo/features/auth/domain/usecases/check_establishment_code.dart';
import 'package:lopitalo/features/auth/presentation/bloc/auth_bloc.dart';

/// Première étape de la connexion du personnel : le code de l'établissement.
/// L'établissement trouvé s'affiche dessous.
class LoginStaffStep extends StatefulWidget {
  const LoginStaffStep({
    super.key,
    required this.initialCode,
    required this.onChanged,
  });

  /// Code déjà connu sur ce téléphone, ou vide.
  final String initialCode;
  final ValueChanged<String> onChanged;

  @override
  State<LoginStaffStep> createState() => _LoginStaffStepState();
}

class _LoginStaffStepState extends State<LoginStaffStep> {
  @override
  void initState() {
    super.initState();
    context.read<AuthBloc>().add(
      AuthEstablishmentCodeChanged(widget.initialCode),
    );
  }

  void _changed(String code) {
    widget.onChanged(code);
    context.read<AuthBloc>().add(AuthEstablishmentCodeChanged(code));
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<AuthBloc, AuthState>(
    buildWhen: (a, b) =>
        a.loginEstablishment != b.loginEstablishment ||
        a.establishmentFailure != b.establishmentFailure,
    builder: (context, state) {
      final error = state.establishmentFailure?.message;
      final found = state.loginEstablishment;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          AppField(
            label: "Code de l'établissement",
            hint: error ?? 'Donné par votre administrateur.',
            error: error != null,
            child: OtpField(
              length: CheckEstablishmentCode.codeLength,
              initialValue: widget.initialCode,
              onChanged: _changed,
            ),
          ),
          if (found != null) ...[
            const SizedBox(height: AppDimens.space12),
            EstablishmentBanner(name: found.name, detail: found.place),
          ],
        ],
      );
    },
  );
}
