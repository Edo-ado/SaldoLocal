import 'package:flutter_test/flutter_test.dart';
import 'package:saldolocal_flutter/archivos/dominio/csv_saldo.dart';
import 'package:saldolocal_flutter/avanzadas/dominio/proyeccion.dart';
import 'package:saldolocal_flutter/datos/esquema.dart';
import 'package:saldolocal_flutter/datos/repositorio_sqlite.dart';
import 'package:saldolocal_flutter/libros/dominio/catalogos.dart';
import 'package:saldolocal_flutter/libros/dominio/libros.dart';
import 'package:saldolocal_flutter/movimientos/aplicacion/operar_movimientos.dart';
import 'package:saldolocal_flutter/movimientos/dominio/actividad.dart';
import 'package:saldolocal_flutter/movimientos/dominio/movimiento.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const banco = (
  id: 'b',
  nombre: 'Banco',
  moneda: 'CRC',
  saldoInicial: 1000000,
  tasa: 1.0,
  tipo: 'Banco',
  apertura: '2026-10-01',
  incluir: true,
);
const efectivo = (
  id: 'e',
  nombre: 'Efectivo',
  moneda: 'CRC',
  saldoInicial: 500000,
  tasa: 1.0,
  tipo: 'Efectivo',
  apertura: '2026-10-01',
  incluir: true,
);
const cuentas = <Cuenta>[banco, efectivo];
const traslado = Movimiento(
  id: 't',
  tipo: TipoMovimiento.transferencia,
  cuenta: 'b',
  destino: 'e',
  fecha: '2026-11-15',
  importe: 100000,
  tasa: 1,
  categoria: 'Transferencia',
  recibido: 100000,
  tasaDestino: 1,
  nota: 'Cajero',
);
const ingreso = Movimiento(
  id: 'i',
  tipo: TipoMovimiento.ingreso,
  cuenta: 'b',
  fecha: '2026-11-23',
  importe: 15000,
  tasa: 1,
  categoria: 'Salario',
  miembro: 'Ana',
);
const gasto = Movimiento(
  id: 'g',
  tipo: TipoMovimiento.gasto,
  cuenta: 'e',
  fecha: '2026-11-20',
  importe: 5000,
  tasa: 1,
  categoria: 'Comida',
  miembro: 'Ana',
  etiqueta: 'Trabajo',
);
const anterior = Movimiento(
  id: 'a',
  tipo: TipoMovimiento.gasto,
  cuenta: 'b',
  fecha: '2026-10-24',
  importe: 1000,
  tasa: 1,
  categoria: 'Comida',
);

void main() {
  sqfliteFfiInit();

  test('Busca por destino, tipo, nota, miembro y etiqueta dentro del mes', () {
    const filas = [anterior, traslado, gasto, ingreso];
    Iterable<String> ids(String consulta, {String mes = '2026-11'}) =>
        buscarActividad(
          filas,
          cuentas,
          mes: mes,
          busqueda: consulta,
        ).map((m) => m.id);
    expect(ids('  EFECTIVO '), ['t', 'g']);
    expect(ids('gasto'), ['g']);
    expect(ids('cajero'), ['t']);
    expect(ids('ANa'), ['g', 'i']);
    expect(ids('trabajo'), ['g']);
    expect(ids('', mes: ''), ['a', 't', 'g', 'i']);
    expect(ids('sin coincidencia'), isEmpty);
  });

  test('La proyección usa 30 fechas inclusivas y flujos positivos, negativos o cero', () {
    const hoy = '2026-11-23';
    const desde = Movimiento(
      id: 'l',
      tipo: TipoMovimiento.gasto,
      cuenta: 'b',
      fecha: '2026-10-25',
      importe: 1000,
      tasa: 2,
      categoria: 'Comida',
    );
    final positivo = proyectar(cuentas, [
      anterior,
      traslado,
      gasto,
      desde,
      ingreso,
    ], hoy);
    expect(positivo.flujo, 8000);
    expect(positivo.estimaciones[90], positivo.patrimonio + 24000);
    final negativo = proyectar(cuentas, [gasto, traslado], hoy);
    expect(negativo.flujo, -5000);
    expect(negativo.estimaciones[60], negativo.patrimonio - 10000);
    final neutro = proyectar(cuentas, [traslado], hoy);
    expect(neutro.estimaciones, {30: 1500000, 60: 1500000, 90: 1500000});
  });

  test(
    'El CSV filtra por período, moneda base histórica, miembro y categoría',
    () {
      const dolares = Movimiento(
        id: 'd',
        tipo: TipoMovimiento.gasto,
        cuenta: 'e',
        fecha: '2026-11-10',
        importe: 300,
        tasa: 500,
        categoria: 'Comida',
        miembro: 'Ana',
      );
      const filas = [anterior, traslado, gasto, ingreso, dolares];
      final filtrado = filtrarExportacionCsv(
        filas,
        mes: '2026-11',
        minimo: '1500',
        maximo: '1500',
        miembro: 'Ana',
        categoria: 'Comida',
      );
      expect(filtrado, [dolares]);
      final csv = leerMovimientosCsv(exportarCsv(cuentas, filtrado));
      expect(csv.single, [
        dolares.fecha,
        'Gasto',
        'Efectivo',
        '',
        '3.00',
        'Comida',
        'Ana',
        '',
        '',
      ]);
      expect(
        () => filtrarExportacionCsv(filas, minimo: '5', maximo: '4'),
        throwsFormatException,
      );
      expect(
        () => filtrarExportacionCsv(filas, mes: '2026-13'),
        throwsFormatException,
      );
    },
  );

  test('Catálogos aislados por libro y etiquetas nuevas guardadas con el movimiento', () async {
    final db = await abrirBase(databaseFactoryFfi, inMemoryDatabasePath);
    addTearDown(db.close);
    final repo = RepositorioSqlite(db);
    for (final libro in ['a', 'b']) {
      await repo.crearLibro((id: libro, nombre: libro, moneda: 'CRC'));
      await repo.crearCuenta(libro, banco);
    }
    await repo.agregarCatalogo('a', TipoCatalogo.categoria, ' Viaje ');
    await repo.agregarCatalogo('a', TipoCatalogo.miembro, ' Ana ');
    await expectLater(
      repo.agregarCatalogo('a', TipoCatalogo.miembro, 'Ana'),
      throwsA(isA<ConflictoDeDatos>()),
    );
    await expectLater(
      repo.agregarCatalogo('a', TipoCatalogo.etiqueta, '  '),
      throwsFormatException,
    );
    await OperarMovimientos(repo).guardar(
      'a',
      tipo: TipoMovimiento.gasto,
      cuenta: banco.id,
      fecha: '2026-11-23',
      expresion: '500',
      categoria: 'Viaje',
      miembro: 'Ana',
      etiqueta: 'Vacaciones',
    );
    final a = await repo.catalogos('a');
    final b = await repo.catalogos('b');
    expect(a[TipoCatalogo.categoria], contains('Viaje'));
    expect(a[TipoCatalogo.miembro], contains('Ana'));
    expect(a[TipoCatalogo.etiqueta], ['Vacaciones']);
    expect(b[TipoCatalogo.categoria], isNot(contains('Viaje')));
    expect(b[TipoCatalogo.miembro], isNot(contains('Ana')));
    expect(b[TipoCatalogo.etiqueta], isEmpty);
  });
}
