import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import '../bloc/ward_bloc.dart';

class WardScreen extends StatelessWidget {
  const WardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<WardBloc, WardState>(
        builder: (context, state) {
          return const Center(
            child: Text('Ward Screen'),
          );
        },
      ),
    );
  }
}
