import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/animations/app_motion.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/feedback/app_loading.dart';
import 'package:lopitalo/core/widgets/layout/app_layout.dart';
import 'package:lopitalo/features/onboarding/presentation/bloc/onboarding_bloc.dart';
import 'package:lopitalo/features/onboarding/presentation/widgets/onboarding_desktop_view.dart';
import 'package:lopitalo/features/onboarding/presentation/widgets/onboarding_paged_view.dart';

/// Présentation de l'application en quatre pages, après l'écran de
/// lancement.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();

  /// Page affichée (état purement visuel).
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goTo(int index, int count) {
    final target = index.clamp(0, count - 1);
    setState(() => _index = target);
    if (_controller.hasClients) {
      _controller.animateToPage(
        target,
        duration: AppMotion.page,
        curve: AppMotion.emphasized,
      );
    }
  }

  void _start() => context.go(AppRoutes.access);

  void _signIn() => context.go(AppRoutes.auth);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.background,
      body: SafeArea(
        child: BlocBuilder<OnboardingBloc, OnboardingState>(
          builder: (context, state) {
            final pages = state.data?.pages;
            if (pages == null) return const AppLoading();
            final count = pages.length;
            final layout = AppLayout.of(context);
            final view = layout.isDesktop
                ? OnboardingDesktopView(
                    pages: pages,
                    index: _index,
                    onNext: () => _goTo(_index + 1, count),
                    onSkip: _start,
                    onSignIn: _signIn,
                  )
                : OnboardingPagedView(
                    pages: pages,
                    index: _index,
                    controller: _controller,
                    tablet: layout.isTablet,
                    onPageChanged: (i) => setState(() => _index = i),
                    onNext: () => _goTo(_index + 1, count),
                    onSkip: _start,
                    onSignIn: _signIn,
                  );
            return CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
                    _goTo(_index + 1, count),
                const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
                    _goTo(_index - 1, count),
              },
              child: Focus(autofocus: true, child: view),
            );
          },
        ),
      ),
    );
  }
}
