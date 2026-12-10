import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import '../bloc/alerts_bloc.dart';

class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<AlertsBloc, AlertsState>(
        builder: (context, state) {
          return const Center(
            child: Text('Alerts Screen'),
          );
        },
      ),
    );
  }
}
