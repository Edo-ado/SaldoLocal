import 'package:flutter_test/flutter_test.dart';
import 'package:saldolocal_flutter/main.dart';

void main() {
  testWidgets('Muestra la pantalla inicial de Saldo Local Flutter', (
    tester,
  ) async {
    await tester.pumpWidget(const MainApp());

    expect(find.text('Saldo Local Flutter'), findsOneWidget);
  });
}
