import 'package:lopitalo/core/widgets/overlays/app_sheet.dart';
import 'package:lopitalo/core/access/app_access.dart';
import 'package:lopitalo/core/widgets/access/access_gate.dart';
import 'enrollment_accounts_sheet.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import '../../domain/repositories/local_sync_repository.dart';
import '../bloc/sync_bloc.dart';

/// L’affichage ne fait que rendre les fragments préparés par le bloc.
class LiveQr extends StatefulWidget {
  const LiveQr({super.key, this.size = AppDimens.qrSize});
  final double size;
  @override
  State<LiveQr> createState() => _LiveQrState();
}

class _LiveQrState extends State<LiveQr> {
  @override
  void initState() {
    super.initState();
    context.read<SyncBloc>().add(
      const LocalSyncRequested(LocalSyncAction.exportQr),
    );
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<SyncBloc, SyncState>(
    buildWhen: (a, b) =>
        a.codes != b.codes ||
        a.qrIndex != b.qrIndex ||
        a.message != b.message ||
        a.busy != b.busy,
    builder: (context, state) => Column(
      children: [
        if (kIsWeb)
          Text(
            'Partage local indisponible sur le web.',
            style: context.text.subtitle,
          )
        else ...[
          if (state.codes.isNotEmpty)
            QrImageView(
              data: state.codes[state.qrIndex],
              size: widget.size,
              backgroundColor: context.palette.surface,
              eyeStyle: QrEyeStyle(
                color: context.palette.ink,
                eyeShape: QrEyeShape.square,
              ),
              dataModuleStyle: QrDataModuleStyle(
                color: context.palette.ink,
                dataModuleShape: QrDataModuleShape.square,
              ),
            ),
          if (state.codes.length > 1)
            Text(
              'QR ${state.qrIndex + 1} sur ${state.codes.length} · défilement automatique',
              style: context.text.caption,
            ),
          if (state.message.isNotEmpty)
            Text(
              state.message,
              style: context.text.subtitle,
              textAlign: TextAlign.center,
            ),
          const SizedBox(height: AppDimens.space16),
          AppButton(
            label: 'QR de secours',
            style: AppButtonStyle.secondary,
            onPressed: state.busy
                ? null
                : () => context.read<SyncBloc>().add(
                    const LocalSyncRequested(LocalSyncAction.exportQr),
                  ),
          ),
          AccessGate(
            action: AppAction.manageDevices,
            child: Padding(
              padding: const EdgeInsets.only(top: AppDimens.space8),
              child: AppButton(
                label: 'Enrôler un téléphone',
                style: AppButtonStyle.secondary,
                onPressed: state.busy
                    ? null
                    : () async {
                        final bloc = context.read<SyncBloc>();
                        final account = await showAppSheet<String>(
                          context: context,
                          builder: (_) => BlocProvider.value(
                            value: bloc,
                            child: const EnrollmentAccountsSheet(),
                          ),
                        );
                        if (account != null && !bloc.isClosed) {
                          bloc.add(
                            LocalSyncRequested(
                              LocalSyncAction.enroll,
                              value: account,
                            ),
                          );
                        }
                      },
              ),
            ),
          ),
        ],
      ],
    ),
  );
}
