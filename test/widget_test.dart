import 'package:flutter_test/flutter_test.dart';

import 'package:caso_fechado/main.dart';

void main() {
  testWidgets('Caso Fechado setup screen renders', (WidgetTester tester) async {
    await tester.pumpWidget(const CasoFechadoApp());

    expect(find.text('CASO FECHADO'), findsOneWidget);
    expect(find.text('JOGAR'), findsOneWidget);
  });
}
