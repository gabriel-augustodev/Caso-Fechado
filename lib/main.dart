import 'package:flutter/material.dart';
import 'game/engine.dart';
import 'ui/screens.dart';

void main() => runApp(const CasoFechadoApp());

class CasoFechadoApp extends StatelessWidget {
  const CasoFechadoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Caso Fechado',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorSchemeSeed: const Color(0xFFB8860B),
      ),
      home: GameRoot(engine: GameEngine()),
    );
  }
}
