import 'package:flutter/material.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import 'archivos/aplicacion/integracion_android.dart';
import 'archivos/dominio/copia_v1.dart';
import 'archivos/presentacion/puerta_bloqueo.dart';
import 'avanzadas/aplicacion/avisos_android.dart';
import 'datos/esquema.dart';
import 'datos/repositorio_sqlite.dart';
import 'dominio/fechas.dart';
import 'presentacion/pantalla_finanzas.dart';
import 'presentacion/tema.dart';

Future<RepositorioSqlite> abrirFinanzas() async {
  final ruta = path.join(await getDatabasesPath(), 'saldo-local.db');
  final repo = RepositorioSqlite(await abrirBase(databaseFactory, ruta));
  try {
    if (await repo.necesitaMigrarWebView()) {
      final anterior = await IntegracionAndroid().datosWebView();
      if (anterior != null) {
        final copia = CopiaV1.leer(
          anterior,
          hoy: fechaLocal(DateTime.now()),
          origenWebView: true,
        );
        await repo.migrarWebView(copia);
      }
    }
  } catch (_) {
    repo.avisoMigracion =
        'No se importaron los datos de WebView. Volvé a abrir la app '
        'para reintentar o restaurá una copia JSON desde Archivos.';
  }
  try {
    await AvisosAndroid().sincronizar();
  } catch (_) {
    debugPrint('No se sincronizaron los recordatorios con Android.');
  }
  return repo;
}

void main() => runApp(const MainApp());

class MainApp extends StatelessWidget {
  const MainApp({super.key, this.abrir = abrirFinanzas});
  final Future<RepositorioSqlite> Function() abrir;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Saldo Local Flutter',
    theme: temaSaldo(),
    builder: (context, child) => PuertaBloqueo(child: child!),
    home: PantallaFinanzas(abrir: abrir),
  );
}
