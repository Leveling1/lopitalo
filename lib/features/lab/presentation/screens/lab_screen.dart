import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import '../bloc/lab_bloc.dart';

class LabScreen extends StatelessWidget {
  const LabScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<LabBloc, LabState>(
        builder: (context, state) {
          return const Center(
            child: Text('Lab Screen'),
          );
        },
      ),
    );
  }
}
