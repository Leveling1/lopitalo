import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/widgets/feedback/data_builder.dart';
import 'package:lopitalo/features/audit/domain/entities/audit_data.dart';
import 'package:lopitalo/features/audit/presentation/bloc/audit_bloc.dart';

/// Construit un écran de l'historique dès que ses données sont lues.
class AuditBuilder extends StatelessWidget {
  const AuditBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, AuditData data) builder;

  @override
  Widget build(BuildContext context) =>
      DataBuilder<AuditBloc, AuditState, AuditData>(
        select: (s) => s.data,
        failed: (s) => s.failure != null && s.data == null,
        onRetry: (c) => c.read<AuditBloc>().add(const AuditRequested()),
        builder: builder,
      );
}
