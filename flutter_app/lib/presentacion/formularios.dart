import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../movimientos/dominio/movimiento.dart';
import 'tema.dart';

String mensajeError(Object error) => switch (error) {
  FormatException(:final message) => message,
  PlatformException(:final message) =>
    message ?? 'Falló el servicio de Android.',
  ConflictoDeDatos() => 'El registro ya existe o cambió. Revisá los datos.',
  _ => 'No se pudo completar la operación.',
};

Future<bool> formulario(
  BuildContext context,
  String titulo,
  List<Widget> Function(VoidCallback actualizar) campos,
  Future<void> Function() guardar,
) async {
  final duracion = duracionInterfaz(context);
  var ocupado = false;
  String? error;
  final aviso = GlobalKey();
  return await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        animationStyle: AnimationStyle(
          duration: duracion,
          reverseDuration: duracion,
          curve: Curves.easeOutCubic,
        ),
        builder: (context) => StatefulBuilder(
          builder: (context, estado) => PopScope(
            canPop: !ocupado,
            child: AlertDialog(
              title: Text(titulo),
              scrollable: true,
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
              content: SizedBox(
                width: 420,
                child: AbsorbPointer(
                  absorbing: ocupado,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: [
                      if (error != null)
                        Semantics(
                          key: aviso,
                          liveRegion: true,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .errorContainer,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Text(
                                error!,
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onErrorContainer,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ...campos(() => estado(() {})),
                    ],
                  ),
                ),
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
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                final destino = aviso.currentContext;
                                if (destino != null) {
                                  Scrollable.ensureVisible(
                                    destino,
                                    duration: duracion,
                                  );
                                }
                              });
                            }
                          }
                        },
                  child: ocupado
                      ? const Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 8,
                          children: [
                            SizedBox.square(
                              dimension: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            Text('Guardando…'),
                          ],
                        )
                      : const Text('Guardar'),
                ),
              ],
            ),
          ),
        ),
      ) ??
      false;
}

Widget texto(
  String etiqueta,
  String inicial,
  ValueChanged<String> cambiar, {
  IconData? icono,
  String? ayuda,
  Widget? accesorio,
  Key? clave,
}) => TextFormField(
  key: clave,
  initialValue: inicial,
  decoration: InputDecoration(
    labelText: etiqueta,
    prefixIcon: icono == null ? null : Icon(icono),
    hintText: ayuda,
    suffixIcon: accesorio,
  ),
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

Widget categoriaSugerida(
  String etiqueta,
  String inicial,
  Iterable<String> disponibles,
  ValueChanged<String> cambiar,
) => Autocomplete<String>(
  initialValue: TextEditingValue(text: inicial),
  optionsBuilder: (entrada) {
    final filtro = entrada.text.trim().toLowerCase();
    return disponibles.where((nombre) => nombre.toLowerCase().contains(filtro));
  },
  onSelected: cambiar,
  fieldViewBuilder: (context, controlador, foco, confirmar) => TextFormField(
    controller: controlador,
    focusNode: foco,
    onChanged: cambiar,
    onFieldSubmitted: (_) => confirmar(),
    decoration: InputDecoration(
      labelText: etiqueta,
      prefixIcon: const Icon(Icons.sell_outlined),
    ),
  ),
);
