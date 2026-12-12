import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/widgets/feedback/data_builder.dart';
import 'package:lopitalo/features/home/domain/entities/home_overview.dart';
import 'package:lopitalo/features/home/presentation/bloc/home_bloc.dart';

/// Construit l'accueil dès que ses données sont lues.
class HomeBuilder extends StatelessWidget {
  const HomeBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, HomeOverview data) builder;

  @override
  Widget build(BuildContext context) =>
      DataBuilder<HomeBloc, HomeState, HomeOverview>(
        select: (s) => s.data,
        failed: (s) => s.failure != null && s.data == null,
        onRetry: (c) => c.read<HomeBloc>().add(const HomeRequested()),
        builder: builder,
      );
}
