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
  Future<void> Function() guardar, {
  Widget Function(BuildContext context)? extra,
}) async {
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
              titlePadding: EdgeInsets.zero,
              title: _Cabecera(
                titulo,
                alCerrar: ocupado ? null : () => Navigator.pop(context),
              ),
              contentPadding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              clipBehavior: Clip.antiAlias,
              scrollable: true,
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 12,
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
                if (extra != null) extra(context),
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

class _Cabecera extends StatelessWidget {
  const _Cabecera(this.titulo, {this.alCerrar});
  final String titulo;
  final VoidCallback? alCerrar;

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        colors: [Color(0xFFF1EAFF), Color(0xFFFFF7ED)],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      ),
      border: Border(bottom: BorderSide(color: lineaSaldo)),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    child: Stack(
      alignment: Alignment.center,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 36),
          child: Text(
            titulo,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: IconButton.filledTonal(
            tooltip: 'Cerrar',
            visualDensity: VisualDensity.compact,
            style: IconButton.styleFrom(
              backgroundColor: const Color(0xFFF3EDF9),
              foregroundColor: tintaSaldo,
            ),
            onPressed: alCerrar,
            icon: const Icon(Icons.close, size: 20),
          ),
        ),
      ],
    ),
  );
}

/// Pestañas de tipo de movimiento (Gasto, Ingreso, Transferencia).
Widget pestanasTipo<T>(
  Map<T, String> opciones,
  T elegido,
  ValueChanged<T> cambiar,
  Color acento,
) => Container(
  padding: const EdgeInsets.all(3),
  decoration: BoxDecoration(
    color: const Color(0xFFF1ECF8),
    borderRadius: BorderRadius.circular(12),
  ),
  child: Row(
    spacing: 5,
    children: [
      for (final o in opciones.entries)
        Expanded(
          child: Material(
            color: o.key == elegido ? acento : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            child: InkWell(
              borderRadius: BorderRadius.circular(9),
              onTap: () => cambiar(o.key),
              child: Container(
                height: 38,
                alignment: Alignment.center,
                child: Text(
                  o.value,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: o.key == elegido ? Colors.white : tintaSaldo,
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  ),
);

const _iconosCategoria = {
  'Alimentación': '🍲',
  'Transporte': '🚌',
  'Hogar': '🏡',
  'Salario': '💼',
  'Comisión': '🧾',
  'Otros': '🗂️',
  'Salud': '🩺',
  'Educación': '📚',
  'Ahorro': '🪙',
  'Viajes': '🧳',
  'Ropa': '👕',
};

/// Cuadrícula de categorías con emoji, como la primera versión.
Widget categoriasGrid(
  Iterable<String> categorias,
  String elegida,
  ValueChanged<String> cambiar,
  Color acento,
  Color suave,
) {
  final lista = categorias.toList();
  Widget celda(String c) => SizedBox(
    height: 55,
    child: Material(
      color: c == elegida ? suave : const Color(0xFFFAF8FC),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(9),
        side: BorderSide(color: c == elegida ? acento : Colors.transparent),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: () => cambiar(c),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _iconosCategoria[c] ?? '🏷️',
              style: const TextStyle(fontSize: 20),
            ),
            Text(
              c,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: c == elegida ? acento : tintaSaldo,
              ),
            ),
          ],
        ),
      ),
    ),
  );
  // Filas de cuatro: LayoutBuilder y Wrap no encajan con el ancho del diálogo.
  return Column(
    spacing: 5,
    children: [
      for (var i = 0; i < lista.length; i += 4)
        Row(
          spacing: 5,
          children: [
            for (var j = i; j < i + 4; j++)
              Expanded(
                child: j < lista.length ? celda(lista[j]) : const SizedBox(),
              ),
          ],
        ),
    ],
  );
}

/// Teclado numérico con operaciones, igual al de la primera versión.
class TecladoImporte extends StatelessWidget {
  const TecladoImporte({
    super.key,
    required this.controlador,
    required this.alCambiar,
    required this.acento,
  });
  final TextEditingController controlador;
  final VoidCallback alCambiar;
  final Color acento;

  static const _teclas = [
    '7', '8', '9', '÷', //
    '4', '5', '6', '×',
    '1', '2', '3', '−',
    ',', '0', '⌫', '+',
  ];

  void _pulsar(String tecla) {
    final operador = {'×': '*', '÷': '/', '−': '-'}[tecla] ?? tecla;
    var valor = controlador.text;
    if (operador == '⌫') {
      valor = valor.isEmpty ? '' : valor.substring(0, valor.length - 1);
    } else if (operador == ',') {
      final ultimo = valor.split(RegExp(r'[+*/-]')).last;
      if (ultimo.contains('.') || ultimo.contains(',')) return;
      valor += ultimo.isEmpty ? '0.' : '.';
    } else {
      valor += operador;
    }
    controlador.value = TextEditingValue(
      text: valor,
      selection: TextSelection.collapsed(offset: valor.length),
    );
    alCambiar();
  }

  // Filas con Expanded: GridView no admite dimensiones intrínsecas en AlertDialog.
  @override
  Widget build(BuildContext context) => Column(
    spacing: 4,
    children: [
      for (var fila = 0; fila < 4; fila++)
        Row(
          spacing: 4,
          children: [
            for (var i = fila * 4; i < fila * 4 + 4; i++)
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: Material(
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: i % 4 == 3 ? acento : const Color(0xFFE2D8EE),
                      ),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _pulsar(_teclas[i]),
                      child: Center(
                        child: Semantics(
                          label: _teclas[i] == '⌫'
                              ? 'Borrar un carácter'
                              : null,
                          child: Text(
                            _teclas[i],
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: i % 4 == 3
                                  ? acento
                                  : const Color(0xFF322544),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
    ],
  );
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
