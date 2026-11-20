import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:saldolocal_flutter/datos/esquema.dart';
import 'package:saldolocal_flutter/datos/repositorio_sqlite.dart';
import 'package:saldolocal_flutter/libros/dominio/libros.dart';
import 'package:saldolocal_flutter/movimientos/aplicacion/guardar_transferencia.dart';
import 'package:saldolocal_flutter/movimientos/dominio/movimiento.dart';

const banco = (
  id: 'b',
  nombre: 'Banco',
  moneda: 'CRC',
  saldoInicial: 2900000,
  tasa: 1.0,
  tipo: 'Banco',
  apertura: '2026-11-01',
  incluir: true,
);
const efectivo = (
  id: 'e',
  nombre: 'Efectivo',
  moneda: 'CRC',
  saldoInicial: 500000,
  tasa: 1.0,
  tipo: 'Efectivo',
  apertura: '2026-11-01',
  incluir: true,
);
const traslado = Movimiento(
  id: 't',
  tipo: TipoMovimiento.transferencia,
  cuenta: 'b',
  destino: 'e',
  fecha: '2026-11-20',
  importe: 1000000,
  recibido: 1000000,
  tasa: 1,
  tasaDestino: 1,
  categoria: 'Transferencia',
);

void main() {
  sqfliteFfiInit();
  late Directory carpeta;
  late String ruta;
  late Database db;
  late RepositorioSqlite repo;

  setUp(() async {
    carpeta = await Directory.systemTemp.createTemp('saldo-prueba-');
    ruta = p.join(carpeta.path, 'saldo.db');
    db = await abrirBase(databaseFactoryFfi, ruta);
    repo = RepositorioSqlite(db);
    for (final id in ['uno', 'dos']) {
      await repo.crearLibro((id: id, nombre: id, moneda: 'CRC'));
      await repo.crearCuenta(id, banco);
    }
    await repo.crearCuenta('uno', efectivo);
  });
  tearDown(() async {
    if (db.isOpen) await db.close();
    await carpeta.delete(recursive: true);
  });

  test(
    'Escrituras simultáneas con el mismo ID guardan una sola operación',
    () async {
      final guardar = GuardarTransferencia(repo);
      Future<bool> intentar() async {
        try {
          await guardar.ejecutar('uno', traslado, comision: 50000);
          return true;
        } on ConflictoDeDatos {
          return false;
        }
      }

      final resultados = await Future.wait([intentar(), intentar()]);
      expect(resultados.where((guardado) => guardado).length, 1);
      final filas = await repo.movimientos('uno');
      expect(filas.length, 2);
      expect(filas.last.id, matches(RegExp(r'^[0-9a-f]{32}$')));
    },
  );

  test(
    'Persiste la transferencia y la comisión independiente al reabrir',
    () async {
      await GuardarTransferencia(repo)
          .ejecutar('uno', traslado, comision: 50000, idComision: 'c');
      await db.close();
      db = await abrirBase(databaseFactoryFfi, ruta);
      repo = RepositorioSqlite(db);
      expect((await repo.libros()).length, 2);
      final cuentas = await repo.cuentas('uno');
      final registros = await repo.movimientos('uno');
      expect(registros.map((m) => m.tipo), [
        TipoMovimiento.transferencia,
        TipoMovimiento.gasto,
      ]);
      int saldo(Cuenta cuenta) => registros.fold(
        cuenta.saldoInicial,
        (n, m) =>
            n -
            (m.cuenta == cuenta.id ? m.importe : 0) +
            (m.destino == cuenta.id ? m.recibido! : 0),
      );
      expect(cuentas.map(saldo), [1850000, 1500000]);
      expect(await repo.movimientos('dos'), isEmpty);
      await db.delete(
        'movimientos',
        where: 'libro=? AND id=?',
        whereArgs: ['uno', 't'],
      );
      expect((await repo.movimientos('uno')).single.id, 'c');
    },
  );

  test(
    'Fallo en la segunda inserción revierte la primera y permite reintentar',
    () async {
      final guardar = GuardarTransferencia(repo);
      await expectLater(
        guardar.ejecutar('uno', traslado, comision: 50000, idComision: 't'),
        throwsA(isA<ConflictoDeDatos>()),
      );
      expect(await repo.movimientos('uno'), isEmpty);
      await guardar.ejecutar('uno', traslado, comision: 50000, idComision: 'c');
      await expectLater(
        guardar.ejecutar('uno', traslado, comision: 50000, idComision: 'c'),
        throwsA(isA<ConflictoDeDatos>()),
      );
      expect((await repo.movimientos('uno')).length, 2);
    },
  );

  test(
    'Rechaza un destino de otro libro aunque el origen tenga el mismo ID',
    () async {
      await expectLater(
        repo.agregar('dos', [traslado]),
        throwsA(isA<ConflictoDeDatos>()),
      );
      expect(await repo.movimientos('dos'), isEmpty);
      expect((await repo.cuentas('dos')).single, banco);
    },
  );

  test('La actualización fallida conserva datos y versión y admite una nueva apertura', () async {
    await db.close();
    final antigua = p.join(carpeta.path, 'v1.db');
    db = await databaseFactoryFfi.openDatabase(
      antigua,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, v) => migrar(db, 0, v),
      ),
    );
    await db.insert('libros', {
      'id': 'anterior',
      'nombre': 'Archivo',
      'moneda': 'CRC',
    });
    // Un objeto con nombre reservado provoca un fallo después de crear metas.
    await db.execute('CREATE TABLE movimientos (anterior TEXT)');
    await db.close();
    await expectLater(
      abrirBase(databaseFactoryFfi, antigua),
      throwsA(isA<DatabaseException>()),
    );
    db = await databaseFactoryFfi.openDatabase(antigua);
    expect(await db.getVersion(), 1);
    expect(
      await db.rawQuery("SELECT name FROM sqlite_master WHERE name='metas'"),
      isEmpty,
    );
    expect((await db.query('libros')).single['nombre'], 'Archivo');
    await db.execute('DROP TABLE movimientos');
    await db.close();
    db = await abrirBase(databaseFactoryFfi, antigua);
    expect(await db.getVersion(), versionEsquema);
    expect((await RepositorioSqlite(db).libros()).single.id, 'anterior');
    expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
  });
}
