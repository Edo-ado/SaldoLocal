import 'package:flutter/material.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import 'datos/esquema.dart';
import 'datos/repositorio_sqlite.dart';
import 'libros/dominio/libros.dart';

Future<List<Libro>> cargarLibros() async {
  final ruta = path.join(await getDatabasesPath(), 'saldo-local.db');
  final db = await abrirBase(databaseFactory, ruta);
  return RepositorioSqlite(db).libros();
}

void main() => runApp(MainApp(cargar: cargarLibros));

class MainApp extends StatefulWidget {
  const MainApp({super.key, required this.cargar});
  final Future<List<Libro>> Function() cargar;
  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  late Future<List<Libro>> libros = widget.cargar();
  @override
  Widget build(BuildContext context) => MaterialApp(
    home: Scaffold(
      appBar: AppBar(title: const Text('Saldo Local Flutter')),
      body: FutureBuilder<List<Libro>>(
        future: libros,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: TextButton(
                onPressed: () => setState(() => libros = widget.cargar()),
                child: const Text(
                  'No se pudieron cargar los libros. Reintentar',
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final disponibles = snapshot.requireData;
          if (disponibles.isEmpty) {
            return const Center(child: Text('Sin libros'));
          }
          return ListView(
            children: [
              for (final libro in disponibles)
                ListTile(
                  title: Text(libro.nombre),
                  subtitle: Text(libro.moneda),
                ),
            ],
          );
        },
      ),
    ),
  );
}
