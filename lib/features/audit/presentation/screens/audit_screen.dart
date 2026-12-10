import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import '../bloc/audit_bloc.dart';

class AuditScreen extends StatelessWidget {
  const AuditScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<AuditBloc, AuditState>(
        builder: (context, state) {
          return const Center(
            child: Text('Audit Screen'),
          );
        },
      ),
    );
  }
}
