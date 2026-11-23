import 'package:flutter/material.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import 'avanzadas/aplicacion/avisos_android.dart';
import 'datos/esquema.dart';
import 'datos/repositorio_sqlite.dart';
import 'presentacion/pantalla_finanzas.dart';
import 'presentacion/tema.dart';

Future<RepositorioSqlite> abrirFinanzas() async {
  final ruta = path.join(await getDatabasesPath(), 'saldo-local.db');
  final db = await abrirBase(databaseFactory, ruta);
  try {
    await AvisosAndroid().sincronizar();
  } catch (error) {
    debugPrint('No se sincronizaron los recordatorios con Android.');
  }
  return RepositorioSqlite(db);
}

void main() => runApp(const MainApp());

class MainApp extends StatelessWidget {
  const MainApp({super.key, this.abrir = abrirFinanzas});
  final Future<RepositorioSqlite> Function() abrir;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Saldo Local Flutter',
    theme: temaSaldo(),
    home: PantallaFinanzas(abrir: abrir),
  );
}
