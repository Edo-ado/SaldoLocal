import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saldolocal_flutter/datos/esquema.dart';
import 'package:saldolocal_flutter/datos/repositorio_sqlite.dart';
import 'package:saldolocal_flutter/main.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<void> esperar(WidgetTester tester, Finder esperado) async {
  // La consulta SQLite se ejecuta en otro isolate.
  for (var i = 0; i < 150; i++) {
    await tester.pump(const Duration(milliseconds: 20));
    if (esperado.evaluate().isNotEmpty) return;
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
  expect(esperado, findsOneWidget);
}

Finder campo(String etiqueta) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.labelText == etiqueta,
);

void main() {
  sqfliteFfiInit();
  testWidgets(
    'Crea un libro y registra una transferencia con comisión desde la pantalla',
    (tester) async {
      await tester.runAsync(() async {
        final db = await abrirBase(databaseFactoryFfi, inMemoryDatabasePath);
        addTearDown(db.close);
        final repo = RepositorioSqlite(db);
        await tester.pumpWidget(MainApp(abrir: () async => repo));
        await esperar(tester, find.text('Sin libros'));
        expect(find.text('Saldo Local Flutter'), findsOneWidget);
        await tester.tap(find.text('Nuevo libro'));
        await tester.pumpAndSettle();
        await tester.enterText(campo('Nombre'), 'Hogar');
        await tester.tap(find.text('Guardar'));
        await esperar(tester, find.widgetWithText(TextButton, 'Nueva cuenta'));
        await tester.pumpAndSettle();

        for (final (nombre, monto) in [
          ('Banco', '29000'),
          ('Efectivo', '5000'),
        ]) {
          await tester.tap(find.widgetWithText(TextButton, 'Nueva cuenta'));
          await tester.pumpAndSettle();
          await tester.enterText(campo('Nombre'), nombre);
          await tester.enterText(campo('Saldo inicial'), monto);
          await tester.tap(find.text('Guardar'));
          await esperar(tester, find.widgetWithText(ListTile, nombre));
          await tester.pumpAndSettle();
        }

        await tester.ensureVisible(find.text('Nuevo movimiento'));
        await tester.tap(find.text('Nuevo movimiento'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Gasto'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Transferencia').last);
        await tester.pumpAndSettle();
        await tester.enterText(campo('Importe o cálculo'), '8000 + 2000');
        await tester.ensureVisible(campo('Comisión (opcional)'));
        await tester.enterText(campo('Comisión (opcional)'), '500');
        await tester.tap(find.text('Guardar'));
        await esperar(tester, find.textContaining('CRC 18500.00'));
        await tester.pumpAndSettle();
        expect(find.textContaining('CRC 15000.00'), findsOneWidget);
        expect((await repo.movimientos((await repo.libroActivo())!)).length, 2);
      });
    },
  );
}
