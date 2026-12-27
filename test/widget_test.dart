import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:uniform_maker_app/app/app.dart';

void main() {
  testWidgets('App carrega a tela do designer', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: UniformMakerApp()));
    await tester.pumpAndSettle();

    expect(find.text('Uniform Maker'), findsOneWidget);
    expect(find.text('Cor da camiseta'), findsOneWidget);
    expect(find.text('Tamanho'), findsOneWidget);
    expect(find.text('Adicionar imagem'), findsOneWidget);
  });
}
