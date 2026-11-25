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

Future<void> esperarAusente(WidgetTester tester, Finder buscado) async {
  for (var i = 0; i < 150; i++) {
    await tester.pump(const Duration(milliseconds: 20));
    if (buscado.evaluate().isEmpty) return;
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
  expect(buscado, findsNothing);
}

Finder campo(String etiqueta) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.labelText == etiqueta,
);

Finder pestana(String nombre) => find.descendant(
  of: find.byType(NavigationBar),
  matching: find.text(nombre),
);

void usarPantallaDeTelefono(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(420, 900);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
}

void main() {
  sqfliteFfiInit();
  testWidgets(
    'Crea un libro y registra una transferencia con comisión desde la pantalla',
    (tester) async {
      usarPantallaDeTelefono(tester);
      await tester.runAsync(() async {
        final db = await abrirBase(databaseFactoryFfi, inMemoryDatabasePath);
        addTearDown(db.close);
        final repo = RepositorioSqlite(db);
        await tester.pumpWidget(MainApp(abrir: () async => repo));
        await esperar(tester, find.text('Sin libros'));
        expect(find.text('Saldo Local'), findsOneWidget);
        await tester.tap(find.text('Nuevo libro'));
        await tester.pumpAndSettle();
        await tester.enterText(campo('Nombre'), 'Hogar');
        await tester.tap(find.text('Guardar'));
        // Un libro nuevo abre en la pestaña Cuentas, como en la primera versión.
        await esperar(tester, find.text('Cuenta'));
        await tester.pumpAndSettle();

        for (final (nombre, monto) in [
          ('Banco', '29000'),
          ('Efectivo', '5000'),
        ]) {
          await tester.tap(find.text('Cuenta'));
          await tester.pumpAndSettle();
          await tester.enterText(campo('Nombre'), nombre);
          await tester.enterText(campo('Saldo inicial'), monto);
          await tester.tap(find.text('Guardar'));
          await esperarAusente(tester, find.text('Nueva cuenta'));
          await tester.pumpAndSettle();
          expect(find.text(nombre), findsOneWidget);
        }

        await tester.tap(pestana('Movimientos'));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(FloatingActionButton));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Transferencia'));
        await tester.pumpAndSettle();
        tester.view.physicalSize = const Size(360, 740);
        addTearDown(tester.view.resetPhysicalSize);
        await tester.pumpAndSettle();
        await tester.enterText(campo('Importe o cálculo'), '1/0');
        await tester.tap(find.text('Guardar'));
        await esperar(
          tester,
          find.text('El importe queda fuera del rango admitido.'),
        );
        await tester.pumpAndSettle();
        expect((await repo.movimientos((await repo.libroActivo())!)), isEmpty);
        await tester.enterText(campo('Importe o cálculo'), '8000 + 2000');
        await tester.pumpAndSettle();
        expect(find.text('Resultado: 10000.00'), findsOneWidget);
        await tester.tap(find.text('Detalles'));
        await tester.pumpAndSettle();
        await tester.enterText(campo('Comisión (opcional)'), '500');
        await tester.tap(find.text('Listo'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Guardar'));
        await esperarAusente(tester, find.text('Registrar movimiento'));
        await tester.pumpAndSettle();
        await tester.tap(pestana('Cuentas'));
        await tester.pumpAndSettle();
        await esperar(tester, find.textContaining('₡18500.00'));
        expect(find.textContaining('₡15000.00'), findsOneWidget);
        expect((await repo.movimientos((await repo.libroActivo())!)).length, 2);
      });
    },
  );
  testWidgets(
    'Selecciona otro libro desde el selector y conserva el libro activo',
    (tester) async {
      usarPantallaDeTelefono(tester);
      await tester.runAsync(() async {
        final db = await abrirBase(databaseFactoryFfi, inMemoryDatabasePath);
        addTearDown(db.close);
        final repo = RepositorioSqlite(db);
        await repo.crearLibro((id: 'hogar', nombre: 'Hogar', moneda: 'CRC'));
        await repo.crearLibro((id: 'viaje', nombre: 'Viaje', moneda: 'USD'));
        await tester.pumpWidget(MainApp(abrir: () async => repo));
        await esperar(tester, find.text(r'$0.00'));
        await tester.pumpAndSettle();
        // Los libros aparecen en la franja sobre el balance, con botón Nuevo.
        expect(find.text('Nuevo'), findsOneWidget);
        await tester.tap(find.text('Hogar'));
        await esperar(tester, find.text('₡0.00'));
        await tester.pumpAndSettle();
        expect(await repo.libroActivo(), 'hogar');
        // Tocar el libro activo permite elegir un ícono propio.
        await tester.tap(find.text('Hogar'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('icono-auto')));
        await tester.pump();
        await tester.tap(find.text('Guardar'));
        await esperarAusente(tester, find.text('Editar libro'));
        await esperarAusente(tester, find.byType(CircularProgressIndicator));
        await tester.pumpAndSettle();
        expect((await repo.iconosLibros())['hogar'], 'auto');
        // Organizar no debe desbordar las baldosas (falla ante cualquier overflow).
        await tester.tap(pestana('Organizar'));
        await tester.pumpAndSettle();
        expect(find.text('Metas'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    },
  );
}
