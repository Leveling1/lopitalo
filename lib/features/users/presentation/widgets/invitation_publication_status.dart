import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/feedback/app_loading.dart';
import '../bloc/users_bloc.dart';

/// La publication distante ne masque jamais le code déjà créé localement.
class InvitationPublicationStatus extends StatelessWidget {
  const InvitationPublicationStatus({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<UsersBloc, UsersState>(
    buildWhen: (a, b) =>
        a.issued != b.issued ||
        a.publicationStatus != b.publicationStatus ||
        a.publicationFailure != b.publicationFailure,
    builder: (context, state) {
      final issued = state.issued;
      if (issued == null) return const SizedBox.shrink();
      if (state.publicationStatus == LoadStatus.loading) {
        return Row(
          children: [
            const AppLoading(),
            const SizedBox(width: AppDimens.space12),
            Expanded(
              child: Text(
                'Publication de l’invitation en cours…',
                style: context.text.subtitle,
              ),
            ),
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            issued.published
                ? 'Invitation disponible en ligne. Le nouveau téléphone doit être connecté à Internet pour la première activation.'
                : state.publicationFailure?.message ??
                      issued.publicationError ??
                      'Invitation locale : rattachez d’abord le téléphone avec le QR d’enrôlement dans Synchronisation.',
            style: context.text.subtitle,
          ),
          if (!issued.published) ...[
            const SizedBox(height: AppDimens.space12),
            AppButton(
              label: 'Publier l’invitation en ligne',
              onPressed: () => context.read<UsersBloc>().add(
                const UsersInvitationPublished(),
              ),
            ),
          ],
        ],
      );
    },
  );
}
