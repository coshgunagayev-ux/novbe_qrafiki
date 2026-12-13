import 'package:flutter/material.dart';
import 'presentation/home_page.dart';

void main() {
  runApp(const NovbeQrafikiApp());
}

class NovbeQrafikiApp extends StatelessWidget {
  const NovbeQrafikiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Növbə Qrafiki',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF1D4ED8), useMaterial3: true),
      home: const HomePage(),
    );
  }
}
