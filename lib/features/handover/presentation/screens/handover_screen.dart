import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import '../bloc/handover_bloc.dart';

class HandoverScreen extends StatelessWidget {
  const HandoverScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<HandoverBloc, HandoverState>(
        builder: (context, state) {
          return const Center(
            child: Text('Handover Screen'),
          );
        },
      ),
    );
  }
}
