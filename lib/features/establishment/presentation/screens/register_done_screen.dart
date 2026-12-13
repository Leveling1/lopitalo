import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/session/session_cubit.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/data/app_avatar.dart';
import 'package:lopitalo/core/widgets/data/key_value_list.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';
import 'package:lopitalo/features/establishment/presentation/widgets/registration_builder.dart';

/// Fin de l'inscription : résumé chiffré et premières actions.
class RegisterDoneScreen extends StatelessWidget {
  const RegisterDoneScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      body: RegistrationBuilder(
        builder: (context, data) => CenteredContent(
          child: CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: _Done(data: data),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Done extends StatelessWidget {
  const _Done({required this.data});

  final RegistrationDraft data;

  void _open(BuildContext context, String route) {
    final session = data.session;
    if (session == null) return;
    context.read<SessionCubit>().open(session);
    context.go(AppRoutes.home);
    if (route != AppRoutes.home) context.push(route);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    const side = EdgeInsets.symmetric(horizontal: AppDimens.space16);
    return Padding(
      padding: const EdgeInsets.only(
        top: AppDimens.space32,
        bottom: AppDimens.space16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: side,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppAvatar(
                  icon: AppIcons.check,
                  size: AppAvatarSize.large,
                  iconSize: AppDimens.iconHero,
                  background: p.brand,
                  foreground: p.onDark,
                ),
                const SizedBox(height: AppDimens.space20),
                Text('${data.name} est prêt', style: t.headlineMedium),
                const SizedBox(height: AppDimens.space8),
                Text(
                  'Tout fonctionne déjà sur ce téléphone, même sans réseau.',
                  style: t.bodyLarge,
                ),
                const SizedBox(height: AppDimens.space24),
                AppCard(
                  child: KeyValueList(
                    items: [
                      for (final (label, count) in data.summary)
                        KeyValue(label, '$count', mono: true),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SectionHeader(title: 'Pour commencer'),
          DividedColumn(
            children: [
              ListRow(
                leading: const AppAvatar(icon: AppIcons.users),
                title: 'Inviter le personnel',
                chevron: true,
                onTap: () => _open(context, AppRoutes.userNew),
              ),
              ListRow(
                leading: const AppAvatar(icon: AppIcons.bed),
                title: 'Admettre un premier patient',
                chevron: true,
                onTap: () => _open(context, AppRoutes.admission),
              ),
            ],
          ),
          const Spacer(),
          const SizedBox(height: AppDimens.space16),
          Padding(
            padding: side,
            child: AppButton(
              label: "Aller à l'accueil",
              expand: true,
              onPressed: () => _open(context, AppRoutes.home),
            ),
          ),
        ],
      ),
    );
  }
}
