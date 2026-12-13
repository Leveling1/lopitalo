import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/layout/form_footer.dart';
import 'package:lopitalo/features/ward/presentation/bloc/ward_bloc.dart';

/// Résultat toujours visible, même lorsque la liste des salles est longue.
class RoomActionFeedback extends StatelessWidget {
  const RoomActionFeedback({super.key});

  @override
  Widget build(BuildContext context) =>
      BlocSelector<WardBloc, WardState, String>(
        selector: (state) =>
            state.actionFailure?.message ??
            switch (state.actionStatus) {
              LoadStatus.loading => 'Enregistrement…',
              LoadStatus.success => 'Enregistré sur cet appareil.',
              _ => '',
            },
        builder: (context, message) => message.isEmpty
            ? const SizedBox.shrink()
            : FormFooter(
                children: [Text(message, style: context.text.subtitle)],
              ),
      );
}
