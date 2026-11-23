import 'package:flutter/material.dart';

import '../../datos/repositorio_sqlite.dart';
import '../../presentacion/formularios.dart';
import '../dominio/catalogos.dart';

class PantallaCatalogos extends StatefulWidget {
  const PantallaCatalogos({super.key, required this.repo, required this.libro});
  final RepositorioSqlite repo;
  final String libro;

  @override
  State<PantallaCatalogos> createState() => _PantallaCatalogosState();
}

class _PantallaCatalogosState extends State<PantallaCatalogos> {
  late var lectura = widget.repo.catalogos(widget.libro);
  void _recargar() => setState(() {
    lectura = widget.repo.catalogos(widget.libro);
  });

  Future<void> _agregar(TipoCatalogo tipo) async {
    var nombre = '';
    final guardado = await formulario(
      context,
      'Agregar ${tipo.singular.toLowerCase()}',
      (_) => [texto('Nombre', '', (v) => nombre = v)],
      () => widget.repo.agregarCatalogo(widget.libro, tipo, nombre),
    );
    if (guardado && mounted) _recargar();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Catálogos')),
    body: SafeArea(
      child: FutureBuilder(
        future: lectura,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: TextButton(
                onPressed: _recargar,
                child: const Text('Reintentar'),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final catalogos = snapshot.requireData;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final tipo in TipoCatalogo.values)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ListTile(
                          title: Text(tipo.plural),
                          trailing: IconButton(
                            tooltip: 'Agregar ${tipo.singular.toLowerCase()}',
                            icon: const Icon(Icons.add),
                            onPressed: () => _agregar(tipo),
                          ),
                        ),
                        if (catalogos[tipo]!.isEmpty)
                          const Text('Sin elementos'),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            for (final item in catalogos[tipo]!)
                              Chip(label: Text(item)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );
}
