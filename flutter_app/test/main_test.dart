import 'package:flutter_test/flutter_test.dart';
import 'package:saldolocal_flutter/main.dart';

void main() {
  testWidgets('Abre la pantalla inicial y carga los libros', (tester) async {
    await tester.pumpWidget(MainApp(cargar: () async => []));
    await tester.pumpAndSettle();
    expect(find.text('Saldo Local Flutter'), findsOneWidget);
    expect(find.text('Sin libros'), findsOneWidget);
  });
}
