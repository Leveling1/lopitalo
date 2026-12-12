import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_link_button.dart';
import 'package:lopitalo/core/widgets/data/app_avatar.dart';
import 'package:lopitalo/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:lopitalo/features/auth/presentation/widgets/access_builder.dart';
import 'package:lopitalo/features/auth/presentation/widgets/pin_pad.dart';
import 'package:lopitalo/features/auth/presentation/widgets/sign_in_listener.dart';

/// Code PIN : reprendre vite après une mise en veille.
class PinScreen extends StatefulWidget {
  const PinScreen({super.key});

  static const length = 4;

  @override
  State<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends State<PinScreen> {
  /// Chiffres saisis (état du champ, purement visuel).
  String _pin = '12';

  void _add(String digit, String identifier) {
    if (_pin.length >= PinScreen.length) return;
    setState(() => _pin += digit);
    if (_pin.length == PinScreen.length) {
      context.read<AuthBloc>().add(AuthSignInRequested(identifier));
    }
  }

  void _erase() {
    if (_pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return Scaffold(
      backgroundColor: context.palette.background,
      body: SafeArea(
        child: SignInListener(
          child: AccessBuilder(
            builder: (context, data) {
              final user = data.lastUser;
              return CustomScrollView(
                slivers: [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Column(
                      children: [
                        const SizedBox(height: AppDimens.space32),
                        AppAvatar(
                          initials: user.initials,
                          size: AppAvatarSize.large,
                        ),
                        const SizedBox(height: AppDimens.space12),
                        Text(user.fullName, style: t.titleLarge),
                        Text(
                          '${user.establishmentName} · ${user.serviceName}',
                          style: t.subtitle,
                        ),
                        const SizedBox(height: AppDimens.space28),
                        PinDots(length: PinScreen.length, filled: _pin.length),
                        const SizedBox(height: AppDimens.space32),
                        PinPad(
                          onDigit: (d) => _add(d, data.phoneIdentifier),
                          onErase: _erase,
                        ),
                        const Spacer(),
                        Padding(
                          padding: const EdgeInsets.only(
                            bottom: AppDimens.space12,
                          ),
                          child: AppLinkButton(
                            label: "Changer d'utilisateur",
                            onPressed: () => context.go(AppRoutes.auth),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
