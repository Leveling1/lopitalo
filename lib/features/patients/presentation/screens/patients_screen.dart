import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import '../bloc/patients_bloc.dart';

class PatientsScreen extends StatelessWidget {
  const PatientsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<PatientsBloc, PatientsState>(
        builder: (context, state) {
          return const Center(
            child: Text('Patients Screen'),
          );
        },
      ),
    );
  }
}
