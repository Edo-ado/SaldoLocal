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

        await tester.scrollUntilVisible(find.text('Nuevo movimiento'), 120);
        await tester.tap(find.text('Nuevo movimiento'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Gasto'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Transferencia').last);
        await tester.pumpAndSettle();
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(360, 680);
        tester.view.viewInsets = const FakeViewPadding(bottom: 220);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetViewInsets);
        await tester.pumpAndSettle();
        await tester.ensureVisible(campo('Importe o cálculo'));
        await tester.enterText(campo('Importe o cálculo'), '1/0');
        await tester.tap(find.text('Guardar'));
        await esperar(
          tester,
          find.text('El importe queda fuera del rango admitido.'),
        );
        await tester.pumpAndSettle();
        expect((await repo.movimientos((await repo.libroActivo())!)), isEmpty);
        await tester.ensureVisible(campo('Importe o cálculo'));
        await tester.enterText(campo('Importe o cálculo'), '8000 + 2000');
        await tester.pumpAndSettle();
        expect(find.text('Resultado: 10000.00'), findsOneWidget);
        await tester.ensureVisible(campo('Comisión (opcional)'));
        await tester.enterText(campo('Comisión (opcional)'), '500');
        await tester.tap(find.text('Guardar'));
        tester.view.resetViewInsets();
        await esperar(tester, find.textContaining('CRC 18500.00'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.textContaining('CRC 15000.00'),
          100,
        );
        expect(find.textContaining('CRC 15000.00'), findsOneWidget);
        expect((await repo.movimientos((await repo.libroActivo())!)).length, 2);
      });
    },
  );
  testWidgets(
    'Selecciona otro libro desde el selector y conserva el libro activo',
    (tester) async {
      await tester.runAsync(() async {
        final db = await abrirBase(databaseFactoryFfi, inMemoryDatabasePath);
        addTearDown(db.close);
        final repo = RepositorioSqlite(db);
        await repo.crearLibro((id: 'hogar', nombre: 'Hogar', moneda: 'CRC'));
        await repo.crearLibro((id: 'viaje', nombre: 'Viaje', moneda: 'USD'));
        await tester.pumpWidget(MainApp(abrir: () async => repo));
        await esperar(tester, find.text('USD 0.00'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Viaje'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Hogar').last);
        await esperar(tester, find.text('CRC 0.00'));
        await tester.pumpAndSettle();
        expect(await repo.libroActivo(), 'hogar');
      });
    },
  );
}
