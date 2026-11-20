import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:saldolocal_flutter/avanzadas/dominio/agenda.dart';
import 'package:saldolocal_flutter/avanzadas/dominio/calendario.dart';
import 'package:saldolocal_flutter/avanzadas/dominio/planes.dart';
import 'package:saldolocal_flutter/avanzadas/dominio/reportes.dart';
import 'package:saldolocal_flutter/datos/esquema.dart';
import 'package:saldolocal_flutter/datos/repositorio_sqlite.dart';
import 'package:saldolocal_flutter/libros/dominio/libros.dart';
import 'package:saldolocal_flutter/libros/dominio/saldos.dart';
import 'package:saldolocal_flutter/movimientos/aplicacion/operar_movimientos.dart';
import 'package:saldolocal_flutter/movimientos/dominio/movimiento.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const Cuenta banco = (
  id: 'banco',
  nombre: 'Banco',
  moneda: 'CRC',
  saldoInicial: 1000000,
  tasa: 1,
  tipo: 'Banco',
  apertura: '2026-01-01',
  incluir: true,
);
const Cuenta dolares = (
  id: 'usd',
  nombre: 'Dólares',
  moneda: 'USD',
  saldoInicial: 10000,
  tasa: 550,
  tipo: 'Banco',
  apertura: '2026-01-01',
  incluir: true,
);

Movimiento gasto(
  String id,
  String fecha,
  int importe, {
  String categoria = 'Comida',
  double tasa = 1,
}) => Movimiento(
  id: id,
  tipo: TipoMovimiento.gasto,
  cuenta: tasa == 1 ? 'banco' : 'usd',
  fecha: fecha,
  importe: importe,
  tasa: tasa,
  categoria: categoria,
  miembro: 'Ana',
  etiqueta: '',
);

void main() {
  sqfliteFfiInit();

  test(
    'Reportes con rango explícito, cuenta de destino y cuatro agrupaciones',
    () {
      final movimientos = [
        const Movimiento(
          id: 'i',
          tipo: TipoMovimiento.ingreso,
          cuenta: 'usd',
          fecha: '2026-02-01',
          importe: 1000,
          tasa: 500,
          categoria: 'Salario',
          miembro: 'Ana',
          etiqueta: 'Trabajo',
        ),
        gasto('g', '2026-02-02', 200, categoria: 'Comida', tasa: 500),
        gasto('otra', '2026-02-04', 9000),
        const Movimiento(
          id: 't',
          tipo: TipoMovimiento.transferencia,
          cuenta: 'banco',
          destino: 'usd',
          fecha: '2026-02-03',
          importe: 50000,
          recibido: 100,
          tasa: 1,
          tasaDestino: 500,
          categoria: 'Transferencia',
        ),
      ];
      final esperados = {
        Agrupar.categoria: ('Salario', 'Comida'),
        Agrupar.cuenta: ('Dólares', 'Dólares'),
        Agrupar.miembro: ('Ana', 'Ana'),
        Agrupar.etiqueta: ('Trabajo', 'Sin etiqueta'),
      };
      for (final grupo in Agrupar.values) {
        final r = calcularReporte(
          [banco, dolares],
          movimientos,
          (
            mes: '2026-03',
            desde: '2026-02-01',
            hasta: '2026-02-03',
            cuenta: 'usd',
          ),
          grupo,
          '2026-02-10',
        );
        expect((r.ingresos, r.gastos), (500000, 100000));
        expect(r.ingresosPorGrupo, {esperados[grupo]!.$1: 500000});
        expect(r.gastosPorGrupo, {esperados[grupo]!.$2: 100000});
        expect(r.patrimonio.last, (fecha: '2026-02-03', neto: 6945000));
      }
      final febrero = calcularReporte(
        [banco, dolares],
        movimientos,
        (mes: '2026-02', desde: null, hasta: null, cuenta: null),
        Agrupar.categoria,
        '2026-03-01',
      );
      expect(febrero.gastos, 109000);
      final marzo = calcularReporte(
        [banco, dolares],
        movimientos,
        (mes: '2026-03', desde: null, hasta: null, cuenta: null),
        Agrupar.categoria,
        '2026-03-01',
      );
      expect(marzo.gastos, 0);
    },
  );

  test('Presupuestos fijos, semanales y mensuales con exceso y exclusión', () {
    Presupuesto plan(PeriodoPresupuesto periodo, {bool excluir = false}) => (
      id: 'p',
      nombre: 'Plan',
      inicio: '2026-01-31',
      fin: '2026-02-06',
      limite: 10000,
      categoria: 'Comida',
      excluir: excluir,
      periodo: periodo,
      acumular: true,
    );
    final filas = [
      gasto('a', '2026-02-01', 12000),
      gasto('b', '2026-02-07', 3000),
      gasto('c', '2026-02-07', 1000, categoria: 'Viaje'),
    ];
    final fijo = estadoPresupuesto(
      plan(PeriodoPresupuesto.fijo),
      filas,
      '2026-02-08',
    );
    expect((fijo.gastado, fijo.disponible), (12000, -2000));
    final semanal = estadoPresupuesto(
      plan(PeriodoPresupuesto.semanal),
      filas,
      '2026-02-07',
    );
    expect(semanal.ventana, (
      inicio: '2026-02-07',
      fin: '2026-02-13',
      anteriores: 1,
    ));
    expect((semanal.asignado, semanal.disponible), (8000, 5000));
    final excluir = estadoPresupuesto(
      plan(PeriodoPresupuesto.semanal, excluir: true),
      filas,
      '2026-02-07',
    );
    expect((excluir.gastado, excluir.asignado), (1000, 20000));
    expect(ventanaPresupuesto(plan(PeriodoPresupuesto.mensual), '2026-02-28'), (
      inicio: '2026-02-28',
      fin: '2026-03-30',
      anteriores: 1,
    ));
  });

  test(
    'Contrasta períodos, filtros y conversión con las funciones de WebView',
    () async {
      final js = await Process.run('node', [
        '-e',
        r"""
      const fs = require("node:fs");
      const vm = require("node:vm");
      const modelo = fs.readFileSync("../assets/model.js", "utf8");
      const periodos = fs.readFileSync("../assets/periodos.js", "utf8");
      const app = fs.readFileSync("../assets/app.js", "utf8");
      const reportes = app.slice(app.indexOf("const dated ="), app.indexOf("// Construye la fila"));
      const datos = {
        accounts: [
          {id:"banco", initial:10000, opened:"2026-01-01", rate:1},
          {id:"usd", initial:100, opened:"2026-01-01", rate:550},
        ],
        entries: [{id:"g",date:"2026-02-28",type:"Gasto",account:"usd",value:2,rate:500}]
      };
      const result = vm.runInNewContext([modelo, periodos, reportes,
        "const filas = dated(); ({gasto:sum(filas,'Gasto'),patrimonio:worth('2026-02-28')," +
        "semanal:budgetWindow({start:'2026-01-31',end:'2026-02-06',repeat:'Semanal'},'2026-02-07')," +
        "mensual:budgetWindow({start:'2026-01-31',end:'2026-02-06',repeat:'Mensual'},'2026-02-28')})"
      ].join("\n"), {b:()=>datos, period:"2026-03",from:"2026-02-28",until:"2026-02-28",
        filterAccount:"usd",view:"Reportes"});
      process.stdout.write(JSON.stringify(result));
    """,
      ]);
      expect(js.exitCode, 0, reason: js.stderr.toString());
      final esperado = jsonDecode(js.stdout as String) as Map<String, dynamic>;
      final reporte = calcularReporte(
        [banco, dolares],
        [gasto('g', '2026-02-28', 200, tasa: 500)],
        (
          mes: '2026-03',
          desde: '2026-02-28',
          hasta: '2026-02-28',
          cuenta: 'usd',
        ),
        Agrupar.categoria,
        '2026-02-28',
      );
      expect(reporte.gastos / 100, esperado['gasto']);
      expect(reporte.patrimonio.single.neto / 100, esperado['patrimonio']);
      for (final (periodo, dia) in [
        (PeriodoPresupuesto.semanal, '2026-02-07'),
        (PeriodoPresupuesto.mensual, '2026-02-28'),
      ]) {
        final periodoJs = esperado[periodo.name] as Map<String, dynamic>;
        final ventana = ventanaPresupuesto((
          id: 'x',
          nombre: 'Plan',
          limite: 10000,
          inicio: '2026-01-31',
          fin: '2026-02-06',
          categoria: null,
          excluir: false,
          periodo: periodo,
          acumular: true,
        ), dia);
        expect(ventana, (
          inicio: periodoJs['start'],
          fin: periodoJs['end'],
          anteriores: periodoJs['previous'],
        ));
      }
    },
  );

  group('Persistencia de funciones avanzadas', () {
    late Database db;
    late RepositorioSqlite repo;
    setUp(() async {
      db = await abrirBase(databaseFactoryFfi, inMemoryDatabasePath);
      repo = RepositorioSqlite(db);
      await repo.crearLibro((id: 'libro', nombre: 'Casa', moneda: 'CRC'));
      await repo.crearCuenta('libro', banco);
      await repo.crearCuenta('libro', dolares);
    });
    tearDown(() async => db.close());

    test(
      'Aporta a una meta en otra moneda, afecta saldos y conserva el vínculo',
      () async {
        const Meta m = (
          id: 'meta',
          nombre: 'Viaje',
          cuenta: 'usd',
          objetivo: 20000,
          fin: '2027-02-01',
          plan: PlanMeta.semanas52,
        );
        await repo.crearMeta('libro', m);
        expect((await repo.metas('libro')).single, m);
        final servicio = OperarMovimientos(repo);
        await servicio.guardar(
          'libro',
          id: 'aporte',
          meta: m.id,
          tipo: TipoMovimiento.transferencia,
          cuenta: 'banco',
          destino: 'usd',
          fecha: '2026-02-01',
          expresion: '5500',
          comision: '100',
        );
        final filas = await repo.movimientos('libro');
        expect(aportado(m, filas), 1000);
        expect(
          filas.where((f) => f.tipo == TipoMovimiento.gasto).single.meta,
          isNull,
        );
        final saldos = Saldos([banco, dolares], filas, '2026-02-01');
        expect(saldos.de('banco'), 440000);
        expect(saldos.de('usd'), 11000);
        expect(pautaMeta(m, DateTime(2026, 2, 1)), 15);
        await repo.borrarMovimiento('libro', 'aporte');
        expect(aportado(m, await repo.movimientos('libro')), 0);
      },
    );

    test(
      'Idempotencia, fin de mes, reanudación y rollback del cursor',
      () async {
        const Recurrencia r = (
          id: 'r',
          cuenta: 'banco',
          destino: 'usd',
          siguiente: '2026-01-31',
          ancla: 31,
          ciclo: Ciclo.mensual,
          tipo: TipoMovimiento.transferencia,
          importe: 55000,
          comision: 500,
          categoria: 'Otros',
          nota: 'Recurrente',
          miembro: 'Ana',
          etiqueta: ' mensual ',
          categoriaComision: 'Bancaria',
        );
        await repo.crearRecurrencia('libro', r, '2026-01-01');
        await db.execute(
          "CREATE TRIGGER prueba_fallo BEFORE INSERT ON movimientos "
          "WHEN NEW.fecha = '2026-02-28' BEGIN SELECT RAISE(ABORT, 'Prueba'); END",
        );
        await expectLater(
          repo.procesarVencidos('2026-03-31'),
          throwsA(anything),
        );
        expect(await repo.movimientos('libro'), isEmpty);
        expect(
          (await repo.recurrencias('libro')).single.siguiente,
          '2026-01-31',
        );
        await db.execute('DROP TRIGGER prueba_fallo');
        await Future.wait([
          repo.procesarVencidos('2026-03-31'),
          repo.procesarVencidos('2026-03-31'),
        ]);
        final movimientos = await repo.movimientos('libro');
        expect(
          movimientos
              .where((m) => m.tipo == TipoMovimiento.transferencia)
              .map((m) => m.fecha),
          ['2026-01-31', '2026-02-28', '2026-03-31'],
        );
        expect(movimientos.length, 6);
        expect(
          (await repo.recurrencias('libro')).single.siguiente,
          '2026-04-30',
        );
        await repo.quitarRecurrencia('libro', r.id);
        await repo.procesarVencidos('2026-05-01');
        expect((await repo.movimientos('libro')).length, 6);
      },
    );

    test('Recordatorio persistido, próxima fecha y cancelación', () async {
      final fecha = DateTime.now().add(const Duration(minutes: 10));
      final r = (id: 'r', mensaje: 'Pago', fecha: fecha, dias: 7);
      await repo.crearRecordatorio('libro', r);
      final guardado = (await repo.recordatorios('libro')).single;
      expect(
        guardado.fecha.millisecondsSinceEpoch,
        fecha.millisecondsSinceEpoch,
      );
      expect(
        proximoRecordatorio(guardado, guardado.fecha),
        guardado.fecha.add(const Duration(days: 7)),
      );
      expect(
        proximoRecordatorio((
          id: 'u',
          mensaje: 'Único',
          fecha: fecha,
          dias: 0,
        ), fecha),
        isNull,
      );
      await repo.quitarRecordatorio('libro', r.id);
      expect(await repo.recordatorios('libro'), isEmpty);
    });
  });
}
