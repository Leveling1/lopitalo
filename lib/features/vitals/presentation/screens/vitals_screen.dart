import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import '../bloc/vitals_bloc.dart';

class VitalsScreen extends StatelessWidget {
  const VitalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<VitalsBloc, VitalsState>(
        builder: (context, state) {
          return const Center(
            child: Text('Vitals Screen'),
          );
        },
      ),
    );
  }
}
