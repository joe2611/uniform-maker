import 'package:flutter/material.dart';
import '../features/designer/screens/designer_screen.dart';
import 'theme.dart';

class UniformMakerApp extends StatelessWidget {
  const UniformMakerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Uniform Maker',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const DesignerScreen(),
    );
  }
}
