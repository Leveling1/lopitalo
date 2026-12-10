import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import '../bloc/sync_bloc.dart';

class SyncScreen extends StatelessWidget {
  const SyncScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<SyncBloc, SyncState>(
        builder: (context, state) {
          return const Center(
            child: Text('Sync Screen'),
          );
        },
      ),
    );
  }
}
