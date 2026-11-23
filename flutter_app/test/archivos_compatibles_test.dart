import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:saldolocal_flutter/archivos/dominio/copia_v1.dart';
import 'package:saldolocal_flutter/archivos/dominio/csv_saldo.dart';
import 'package:saldolocal_flutter/datos/esquema.dart';
import 'package:saldolocal_flutter/datos/repositorio_sqlite.dart';
import 'package:saldolocal_flutter/libros/dominio/saldos.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const hoy = '2026-11-23';

const fuente = r'''
  const fs=require("node:fs"), vm=require("node:vm");
  const código=["model.js","copia.js"].map(k=>fs.readFileSync("test/referencia_webview/"+k,"utf8")).join("\n");
  const datos=vm.runInNewContext(código + [
    "const libro=makeBook('Casa');",
    "libro.id='libro';",
    "libro.accounts.push({id:'banco',name:'Banco',currency:'CRC',initial:29000,rate:1,kind:'Banco'},",
    " {id:'efectivo',name:'Efectivo',currency:'CRC',initial:5000,rate:1,kind:'Efectivo',opened:'2026-01-01'});",
    "libro.goals.push({id:'viaje',name:'Viaje',account:'efectivo',limit:50000,end:'2027-12-01',plan:'Semanal'});",
    "libro.budgets.push({id:'p',name:'Semana',start:'2026-11-01',end:'2026-11-30',limit:30000,repeat:'Semanal',carry:'Sí'});",
    "libro.schedules.push({id:'r',next:'2027-01-31',anchor:31,cycle:'Mensual',data:{type:'Ingreso',account:'banco',value:'2*200',category:'Salario'}});",
    "libro.reminders.push({id:'aviso',note:'Pago',when:'2027-01-01T15:00:00Z',days:7});",
    "saveEntry(libro,{type:'Transferencia',account:'banco',to:'efectivo',date:'2026-11-20',value:10000,fee:500,goal:'viaje',note:'Pago, con comillas'});",
    "validateBackup({version:1,books:[libro],active:libro.id})"
  ].join("\n"), {crypto:require("node:crypto").webcrypto});
  process.stdout.write(JSON.stringify(datos));
''';

void main() {
  sqfliteFfiInit();
  late String legado;
  setUpAll(() async {
    final js = await Process.run('node', ['-e', fuente], stdoutEncoding: utf8);
    expect(js.exitCode, 0, reason: js.stderr.toString());
    legado = js.stdout as String;
  });

  late Database db;
  late RepositorioSqlite repo;
  setUp(() async {
    db = await abrirBase(databaseFactoryFfi, inMemoryDatabasePath);
    repo = RepositorioSqlite(db);
  });
  tearDown(() async => db.close());

  test('Restaura y vuelve a exportar una copia creada por WebView', () async {
    await repo.restaurarCopia(CopiaV1.leer(legado, hoy: hoy));
    final cuentas = await repo.cuentas('libro');
    final movimientos = await repo.movimientos('libro');
    final saldos = Saldos(cuentas, movimientos, hoy);
    expect(saldos.de('banco'), 1850000);
    expect(saldos.de('efectivo'), 1500000);
    expect(cuentas.first.apertura, '2026-11-20');
    expect((await repo.metas('libro')).single.nombre, 'Viaje');
    expect((await repo.recurrencias('libro')).single.importe, 40000);
    expect((await repo.presupuestos('libro')).single.acumular, isTrue);
    expect((await repo.recordatorios('libro')).single.dias, 7);
    expect(await repo.libroActivo(), 'libro');

    final exportado = await repo.exportarCopia();
    final js = await Process.run('node', [
      '-e',
      r'''
      const fs=require("node:fs"), vm=require("node:vm");
      const copia=JSON.parse(process.argv[1]);
      const modelo=["model.js","copia.js"].map(k=>fs.readFileSync("test/referencia_webview/"+k,"utf8")).join("\n");
      vm.runInNewContext(modelo+"\nvalidateBackup(copia);",{copia,crypto:require("node:crypto").webcrypto});
    ''',
      exportado,
    ]);
    expect(js.exitCode, 0, reason: js.stderr.toString());
    await repo.restaurarCopia(CopiaV1.leer(exportado, hoy: hoy));
    expect(await repo.exportarCopia(), exportado);
  });

  test(
    'Rechaza una copia incoherente y revierte el reemplazo completo',
    () async {
      await repo.restaurarCopia(CopiaV1.leer(legado, hoy: hoy));
      final anterior = await repo.exportarCopia();
      final datos = jsonDecode(legado) as Map<String, dynamic>;
      datos['books'][0]['entries'][1]['account'] = 'inexistente';
      final invalida = CopiaV1.leer(jsonEncode(datos), hoy: hoy);
      await expectLater(repo.restaurarCopia(invalida), throwsA(anything));
      expect(await repo.exportarCopia(), anterior);
      expect(
        () => CopiaV1.leer('{"version":2}', hoy: hoy),
        throwsFormatException,
      );
      expect(() => CopiaV1.leer('{', hoy: hoy), throwsFormatException);
    },
  );

  test('La importación WebView revierte una interrupción y se puede reintentar una sola vez', () async {
    final datos = jsonDecode(legado) as Map<String, dynamic>..remove('version');
    final copia = CopiaV1.leer(
      jsonEncode(datos),
      hoy: hoy,
      origenWebView: true,
    );
    await db.execute(
      "CREATE TRIGGER interrumpir BEFORE INSERT ON movimientos "
      "BEGIN SELECT RAISE(ABORT,'Interrupción de prueba'); END",
    );
    await expectLater(repo.migrarWebView(copia), throwsA(anything));
    expect(await repo.libros(), isEmpty);
    expect(await repo.necesitaMigrarWebView(), isTrue);
    await db.execute('DROP TRIGGER interrumpir');
    expect(await repo.migrarWebView(copia), isTrue);
    expect(await repo.migrarWebView(copia), isFalse);
    expect((await repo.movimientos('libro')).length, 2);
    expect(await repo.necesitaMigrarWebView(), isFalse);
  });

  test('El CSV conserva notas y comillas y rechaza un lote inválido sin escritura parcial', () async {
    await repo.restaurarCopia(CopiaV1.leer(legado, hoy: hoy));
    final cabecera = camposCsv.join(',');
    final csv =
        '\uFEFF$cabecera\r\n2026-11-22,Gasto,Banco,,20,Comida,Yo,,"Línea 1,\r\n""línea 2"""\r\n';
    final filas = leerMovimientosCsv(csv);
    expect(filas.single.last, 'Línea 1,\r\n"línea 2"');
    final mal = [
      ...filas,
      [...filas.single]..[2] = 'Otra cuenta',
    ];
    await expectLater(repo.importarCsv('libro', mal), throwsFormatException);
    expect((await repo.movimientos('libro')).length, 2);
    await repo.importarCsv('libro', filas);
    final m = await repo.movimientos('libro');
    final exportado = exportarCsv(await repo.cuentas('libro'), m);
    expect(leerMovimientosCsv(exportado).last.last, filas.single.last);
    expect(() => leerMovimientosCsv('invalid,header'), throwsFormatException);
  });
}
