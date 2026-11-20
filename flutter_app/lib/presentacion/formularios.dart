import 'package:flutter/material.dart';

import '../movimientos/dominio/movimiento.dart';

String mensajeError(Object error) => switch (error) {
  FormatException(:final message) => message,
  ConflictoDeDatos() => 'El registro ya existe o cambió. Revisá los datos.',
  _ => 'No se pudo completar la operación.',
};

Future<bool> formulario(
  BuildContext context,
  String titulo,
  List<Widget> Function(VoidCallback actualizar) campos,
  Future<void> Function() guardar,
) async {
  var ocupado = false;
  String? error;
  return await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) => StatefulBuilder(
          builder: (context, estado) => PopScope(
            canPop: !ocupado,
            child: AlertDialog(
              title: Text(titulo),
              scrollable: true,
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ...campos(() => estado(() {})),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: ocupado ? null : () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: ocupado
                      ? null
                      : () async {
                          estado(() {
                            ocupado = true;
                            error = null;
                          });
                          try {
                            await guardar();
                            if (context.mounted) Navigator.pop(context, true);
                          } catch (e) {
                            if (context.mounted) {
                              estado(() {
                                ocupado = false;
                                error = mensajeError(e);
                              });
                            }
                          }
                        },
                  child: Text(ocupado ? 'Guardando…' : 'Guardar'),
                ),
              ],
            ),
          ),
        ),
      ) ??
      false;
}

Widget texto(String etiqueta, String inicial, ValueChanged<String> cambiar) =>
    TextFormField(
      initialValue: inicial,
      decoration: InputDecoration(labelText: etiqueta),
      onChanged: cambiar,
    );

Widget opcion<T>(
  String etiqueta,
  T? elegido,
  Map<T, String> opciones,
  ValueChanged<T?> cambiar,
) => DropdownButtonFormField<T>(
  key: ValueKey((etiqueta, elegido)),
  initialValue: elegido,
  decoration: InputDecoration(labelText: etiqueta),
  isExpanded: true,
  items: [
    for (final item in opciones.entries)
      DropdownMenuItem(value: item.key, child: Text(item.value)),
  ],
  onChanged: cambiar,
);
