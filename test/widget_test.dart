import 'package:flutter_test/flutter_test.dart';

import 'package:caso_fechado/main.dart';

void main() {
  testWidgets('Caso Fechado setup flow navigates Home -> Jogadores -> Funções', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const CasoFechadoApp());

    expect(find.text('CASO FECHADO'), findsOneWidget);
    expect(find.text('👑  NOVO JOGO'), findsOneWidget);
    expect(find.text('👥  BIBLIOTECA DE JOGADORES'), findsOneWidget);

    await tester.tap(find.text('👑  NOVO JOGO'));
    await tester.pumpAndSettle();
    expect(find.text('Jogadores (5)'), findsOneWidget);
    expect(find.text('PRÓXIMO'), findsOneWidget);

    await tester.tap(find.text('PRÓXIMO'));
    await tester.pumpAndSettle();
    expect(find.text('Funções'), findsOneWidget);
    expect(find.text('Modo com funções aleatórias'), findsOneWidget);
    expect(find.text('COMEÇAR PARTIDA'), findsOneWidget);
  });
}
