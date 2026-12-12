import 'package:flutter/material.dart';
import '../bloc/establishment_bloc.dart';

class EstablishmentScreen extends StatelessWidget {
  const EstablishmentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<EstablishmentBloc, EstablishmentState>(
        builder: (context, state) {
          return const Center(
            child: Text('Establishment Screen'),
          );
        },
      ),
    );
  }
}
