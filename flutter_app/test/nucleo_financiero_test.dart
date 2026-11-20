import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:saldolocal_flutter/datos/esquema.dart';
import 'package:saldolocal_flutter/datos/repositorio_sqlite.dart';
import 'package:saldolocal_flutter/libros/dominio/libros.dart';
import 'package:saldolocal_flutter/libros/dominio/saldos.dart';
import 'package:saldolocal_flutter/movimientos/aplicacion/operar_movimientos.dart';
import 'package:saldolocal_flutter/movimientos/dominio/movimiento.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const hoy = '2026-11-20';
Cuenta cuenta(
  String id,
  int inicial, {
  String moneda = 'CRC',
  double tasa = 1,
  String tipo = 'Banco',
  bool incluir = true,
  String apertura = hoy,
}) => (
  id: id,
  nombre: id,
  moneda: moneda,
  tasa: tasa,
  saldoInicial: inicial,
  tipo: tipo,
  apertura: apertura,
  incluir: incluir,
);

void main() {
  sqfliteFfiInit();
  late Directory temp;
  late String ruta;
  late Database db;
  late RepositorioSqlite repo;
  late OperarMovimientos operaciones;
  const libro = 'hogar';

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('nucleo-saldo-');
    ruta = path.join(temp.path, 'saldo.db');
    db = await abrirBase(databaseFactoryFfi, ruta);
    repo = RepositorioSqlite(db);
    operaciones = OperarMovimientos(repo);
    await repo.crearLibro((id: libro, nombre: 'Hogar', moneda: 'crc'));
    await repo.crearCuenta(libro, cuenta('Banco', 2900000));
    await repo.crearCuenta(libro, cuenta('Efectivo', 500000, tipo: 'Efectivo'));
  });
  tearDown(() async {
    if (db.isOpen) await db.close();
    await temp.delete(recursive: true);
  });

  Future<Saldos> saldos([String hasta = hoy]) async =>
      Saldos(await repo.cuentas(libro), await repo.movimientos(libro), hasta);

  Future<void> transferencia({
    String? editar,
    String? id,
    String comision = '',
    String importe = '10000',
  }) => operaciones.guardar(
    libro,
    id: id,
    editar: editar,
    tipo: TipoMovimiento.transferencia,
    cuenta: 'Banco',
    destino: 'Efectivo',
    fecha: hoy,
    expresion: importe,
    comision: comision,
  );

  test(
    'Los libros aíslan sus cuentas y guardan la selección después de reiniciar',
    () async {
      await repo.crearLibro((id: 'viaje', nombre: 'Viaje', moneda: 'USD'));
      expect(await repo.libroActivo(), 'viaje');
      await repo.crearCuenta('viaje', cuenta('Banco', 12000, moneda: 'USD'));
      await repo.renombrarLibro(libro, ' Casa ');
      await repo.seleccionarLibro(libro);
      await db.close();
      db = await abrirBase(databaseFactoryFfi, ruta);
      repo = RepositorioSqlite(db);
      expect(await repo.libroActivo(), libro);
      expect((await repo.libros()).first.nombre, 'Casa');
      expect((await repo.cuentas(libro)).first.saldoInicial, 2900000);
      expect((await repo.cuentas('viaje')).single.saldoInicial, 12000);
      await expectLater(
        repo.seleccionarLibro('inexistente'),
        throwsA(isA<ConflictoDeDatos>()),
      );
      expect(await repo.libroActivo(), libro);
    },
  );

  test(
    'La comisión es independiente al editar y borrar la transferencia',
    () async {
      await transferencia(id: 'traslado', comision: '500');
      final guardado = await saldos();
      expect(guardado.de('Banco'), 1850000);
      expect(guardado.de('Efectivo'), 1500000);
      await transferencia(editar: 'traslado', importe: '8000');
      final editado = await saldos();
      expect(editado.de('Banco'), 2050000);
      expect(editado.de('Efectivo'), 1300000);
      await repo.borrarMovimiento(libro, 'traslado');
      final finalizado = await saldos();
      expect(finalizado.de('Banco'), 2850000);
      expect(finalizado.de('Efectivo'), 500000);
      final cargo = (await repo.movimientos(libro)).single;
      expect(cargo.tipo, TipoMovimiento.gasto);
      expect(cargo.importe, 50000);
    },
  );

  test(
    'Ingreso y gasto admiten edición, borrado y fecha de corte inclusiva',
    () async {
      for (final tipo in [TipoMovimiento.ingreso, TipoMovimiento.gasto]) {
        final id = tipo.name;
        await operaciones.guardar(
          libro,
          id: id,
          tipo: tipo,
          cuenta: 'Banco',
          fecha: '2026-11-21',
          expresion: tipo == TipoMovimiento.ingreso ? '100' : '40',
        );
        await operaciones.guardar(
          libro,
          editar: id,
          tipo: tipo,
          cuenta: 'Banco',
          fecha: '2026-11-21',
          expresion: tipo == TipoMovimiento.ingreso ? '200' : '60',
        );
      }
      expect((await saldos()).de('Banco'), 2900000);
      expect((await saldos('2026-11-21')).de('Banco'), 2914000);
      await repo.borrarMovimiento(libro, 'ingreso');
      await repo.borrarMovimiento(libro, 'gasto');
      expect(await repo.movimientos(libro), isEmpty);
    },
  );

  test('Pagar y cobrar afectan deuda y saldos como transferencias', () async {
    await repo.crearCuenta(libro, cuenta('Deuda', 300000, tipo: 'Por pagar'));
    await repo.crearCuenta(
      libro,
      cuenta('Préstamo', 200000, tipo: 'Por cobrar'),
    );
    await repo.crearCuenta(libro, cuenta('Oculta', 900000, incluir: false));
    await repo.crearCuenta(
      libro,
      cuenta('Futura', 900000, apertura: '2026-11-21'),
    );
    final cuentas = await repo.cuentas(libro);
    expect((await saldos()).patrimonio(cuentas), (
      activos: 3600000,
      deuda: 300000,
      neto: 3300000,
    ));
    await operaciones.liquidar(
      libro,
      prestamo: 'Deuda',
      contrapartida: 'Banco',
      fecha: hoy,
      expresion: '1000',
    );
    await operaciones.liquidar(
      libro,
      prestamo: 'Préstamo',
      contrapartida: 'Banco',
      fecha: hoy,
      expresion: '500',
    );
    final saldo = await saldos();
    expect(saldo.de('Banco'), 2850000);
    expect(saldo.de('Deuda'), -200000);
    expect(saldo.de('Préstamo'), 150000);
    expect(saldo.de('Futura'), 0);
    expect(saldo.patrimonio(cuentas), (
      activos: 3500000,
      deuda: 200000,
      neto: 3300000,
    ));
    expect(
      (await repo.movimientos(libro)).map((m) => m.tipo),
      everyElement(TipoMovimiento.transferencia),
    );
  });

  test('Propaga tasas actuales por moneda y conserva las de cuentas sin cambios al editar', () async {
    await repo.crearCuenta(libro, cuenta('USD 1', 0, moneda: 'USD', tasa: 500));
    await repo.crearCuenta(libro, cuenta('USD 2', 0, moneda: 'USD', tasa: 500));
    Future<void> guardar({String? editar, String destino = 'USD 1'}) =>
        operaciones.guardar(
          libro,
          id: 'cambio',
          editar: editar,
          tipo: TipoMovimiento.transferencia,
          cuenta: 'Banco',
          destino: destino,
          fecha: hoy,
          expresion: '2000',
        );
    await guardar();
    await repo.editarCuenta(
      libro,
      cuenta('USD 1', 0, moneda: 'USD', tasa: 550),
    );
    expect(
      (await repo.cuentas(libro))
          .where((c) => c.moneda == 'USD')
          .map((c) => c.tasa),
      [550, 550],
    );
    expect(
      (await saldos()).patrimonio(await repo.cuentas(libro)).neto,
      3420000,
    );
    await guardar(editar: 'cambio');
    expect((await repo.movimientos(libro)).single.tasaDestino, 500);
    expect((await repo.movimientos(libro)).single.recibido, 400);
    await guardar(editar: 'cambio', destino: 'USD 2');
    expect((await repo.movimientos(libro)).single.tasaDestino, 550);
    expect((await repo.movimientos(libro)).single.recibido, 364);
    await expectLater(
      repo.editarCuenta(libro, cuenta('USD 2', 0, moneda: 'EUR', tasa: 600)),
      throwsFormatException,
    );
    expect((await repo.cuentas(libro)).last.moneda, 'USD');
  });

  test(
    'Errores de origen, importe, comisión y fecha no dejan registros parciales',
    () async {
      await expectLater(transferencia(comision: '-1'), throwsFormatException);
      for (final (origen, destino, fecha, importe) in [
        ('Banco', 'Banco', hoy, '10'),
        ('Banco', 'otro', hoy, '10'),
        ('Banco', 'Efectivo', '2026-02-30', '10'),
        ('Banco', 'Efectivo', hoy, '0'),
      ]) {
        await expectLater(
          operaciones.guardar(
            libro,
            tipo: TipoMovimiento.transferencia,
            cuenta: origen,
            destino: destino,
            fecha: fecha,
            expresion: importe,
          ),
          throwsFormatException,
        );
      }
      expect(await repo.movimientos(libro), isEmpty);
    },
  );
}
