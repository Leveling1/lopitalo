import 'package:flutter/material.dart';
import 'package:lopitalo/core/themes/app_theme.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lopitalo',
      theme: AppTheme.light,
      home: const SizedBox.expand(
        child: Center(
          child: Text('Hello World'),
        ),
      ),
    );
  }
}
