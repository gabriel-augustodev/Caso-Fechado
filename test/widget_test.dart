import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:caso_fechado/main.dart';

void main() {
  testWidgets('Caso Fechado setup flow navigates Home -> Biblioteca -> Jogadores -> Funções', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const CasoFechadoApp());

    expect(find.text('CASO FECHADO'), findsOneWidget);
    expect(find.text('👑  NOVO JOGO'), findsOneWidget);
    expect(find.text('👥  BIBLIOTECA DE JOGADORES'), findsOneWidget);

    // Home -> Biblioteca -> Voltar
    await tester.tap(find.text('👥  BIBLIOTECA DE JOGADORES'));
    await tester.pumpAndSettle();
    expect(find.text('Biblioteca (0)'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    // Home -> Jogadores -> Funções
    await tester.tap(find.text('👑  NOVO JOGO'));
    await tester.pumpAndSettle();
    expect(find.text('Jogadores (5)'), findsOneWidget);

    await tester.tap(find.text('PRÓXIMO'));
    await tester.pumpAndSettle();
    expect(find.text('Funções'), findsOneWidget);
    expect(find.text('Modo com funções aleatórias'), findsOneWidget);
    expect(find.text('COMEÇAR PARTIDA'), findsOneWidget);
  });
}
