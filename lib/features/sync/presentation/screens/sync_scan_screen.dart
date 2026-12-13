import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import '../../domain/repositories/local_sync_repository.dart';
import '../bloc/sync_bloc.dart';

/// La caméra produit un événement ; toute validation reste dans le moteur.
class SyncScanScreen extends StatefulWidget {
  const SyncScanScreen({super.key});
  @override
  State<SyncScanScreen> createState() => _SyncScanScreenState();
}

class _SyncScanScreenState extends State<SyncScanScreen>
    with WidgetsBindingObserver {
  MobileScannerController? _camera;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    context.read<SyncBloc>().add(const SyncScanOpened());
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      _camera = MobileScannerController(
        formats: [BarcodeFormat.qrCode],
        detectionSpeed: DetectionSpeed.noDuplicates,
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final camera = _camera;
    if (camera == null || !camera.value.hasCameraPermission) return;
    if (state == AppLifecycleState.resumed) {
      camera.start();
    } else {
      camera.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _camera?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<SyncBloc, SyncState>(
    listenWhen: (a, b) => a.complete != b.complete,
    listener: (context, state) {
      if (state.complete) {
        if (state.invitationCode != null) {
          context.pushReplacement(
            AppRoutes.invite,
            extra: state.invitationCode,
          );
        } else if (state.enrolled) {
          context.go(AppRoutes.auth);
        } else {
          context.pop();
        }
      }
    },
    builder: (context, state) => AppPage(
      background: context.palette.camera,
      topBar: AppTopBar(
        title: 'Scanner un code',
        leading: TopBarLeading.close,
        background: context.palette.camera,
        foreground: context.palette.onDark,
      ),
      body: Stack(
        alignment: Alignment.center,
        children: [
          if (_camera != null)
            MobileScanner(
              controller: _camera!,
              onDetect: (capture) {
                if (state.busy) return;
                for (final barcode in capture.barcodes) {
                  final value = barcode.rawValue;
                  if (value != null) {
                    context.read<SyncBloc>().add(
                      LocalSyncRequested(
                        LocalSyncAction.importQr,
                        value: value,
                      ),
                    );
                    break;
                  }
                }
              },
              errorBuilder: (context, error) => Center(
                child: Text(
                  'Caméra indisponible. Autorisez son accès dans les réglages du téléphone.',
                  style: context.text.subtitle.copyWith(
                    color: context.palette.onDark,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else
            Text(
              'Lecture locale indisponible sur cette plateforme.',
              style: context.text.item.copyWith(color: context.palette.onDark),
            ),
          Positioned(
            bottom: AppDimens.cameraBottom,
            left: AppDimens.space16,
            right: AppDimens.space16,
            child: Text(
              state.message.isEmpty
                  ? 'Visez le code du collègue'
                  : state.message,
              style: context.text.item.copyWith(color: context.palette.onDark),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    ),
  );
}
