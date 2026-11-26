import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../movimientos/dominio/movimiento.dart';
import 'iconos.dart';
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
  bool fijo = false,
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
              // En modo fijo el contenido cabe sin desplazarse; el scroll es solo un respaldo
              // para pantallas muy bajas o con un aviso de error.
              scrollable: true,
              insetPadding: EdgeInsets.symmetric(
                horizontal: 12,
                vertical: fijo ? 12 : 16,
              ),
              content: SizedBox(
                width: 420,
                // Ventana alta: ocupa casi toda la pantalla.
                height: fijo ? _altoFijo(context) : null,
                child: AbsorbPointer(
                  absorbing: ocupado,
                  child: Column(
                    mainAxisSize: fijo ? MainAxisSize.max : MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: fijo ? 8 : 12,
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

double _altoFijo(BuildContext context) {
  final medidas = MediaQuery.of(context);
  // Cabecera, botones, márgenes del diálogo y zonas seguras del sistema.
  return (medidas.size.height - medidas.padding.vertical - 250).clamp(
    530,
    double.infinity,
  );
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

/// Cuadrícula de categorías con ícono; se desplaza solo si no caben todas.
Widget categoriasGrid(
  Iterable<String> categorias,
  String elegida,
  ValueChanged<String> cambiar,
  Color acento,
  Color suave,
) => GridView.count(
  crossAxisCount: 4,
  mainAxisSpacing: 6,
  crossAxisSpacing: 6,
  childAspectRatio: 1.2,
  padding: EdgeInsets.zero,
  children: [
    for (final c in categorias)
      Material(
        color: c == elegida ? suave : const Color(0xFFFAF8FC),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: c == elegida ? acento : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => cambiar(c),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 5,
            children: [
              iconoHuge(
                iconoCategoria(c),
                size: 26,
                color: c == elegida ? acento : tintaSaldo,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Text(
                  c,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: c == elegida ? acento : tintaSaldo,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
  ],
);

typedef OpcionCuenta = ({
  String id,
  String nombre,
  IconoHuge icono,
  String saldo,
});

/// Selector de cuenta en tarjetas con ícono, nombre y saldo.
Widget selectorCuenta(
  String titulo,
  List<OpcionCuenta> opciones,
  String? elegida,
  ValueChanged<String> cambiar,
  Color acento,
  Color suave,
) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  spacing: 5,
  children: [
    Text(
      titulo,
      style: const TextStyle(
        color: apagadoSaldo,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    ),
    SizedBox(
      height: 58,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final o in opciones)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Material(
                color: o.id == elegida ? suave : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: o.id == elegida ? acento : lineaSaldo,
                    width: o.id == elegida ? 1.5 : 1,
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => cambiar(o.id),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 8,
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: o.id == elegida
                                ? acento
                                : const Color(0xFFF1ECF8),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: iconoHuge(
                            o.icono,
                            size: 19,
                            color: o.id == elegida ? Colors.white : tintaSaldo,
                          ),
                        ),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              o.nombre,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            if (o.saldo.isNotEmpty)
                              Text(
                                o.saldo,
                                style: const TextStyle(
                                  color: apagadoSaldo,
                                  fontSize: 11,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  ],
);

/// Teclado numérico con operaciones, igual al de la primera versión.
class TecladoImporte extends StatelessWidget {
  const TecladoImporte({
    super.key,
    required this.controlador,
    required this.alCambiar,
    required this.acento,
    this.altoTecla = 38,
  });
  final double altoTecla;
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

  // Teclas compactas de alto fijo.
  @override
  Widget build(BuildContext context) => Column(
    spacing: 6,
    children: [
      for (var fila = 0; fila < 4; fila++)
        SizedBox(
          height: altoTecla,
          child: Row(
            spacing: 6,
            children: [
              for (var i = fila * 4; i < fila * 4 + 4; i++)
                Expanded(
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
                              fontSize: 16,
                              height: 1,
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
            ],
          ),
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

/// Botón que despliega la lista de cuentas; el elegido se ve en el propio botón.
Widget desplegableCuenta(
  String titulo,
  List<OpcionCuenta> opciones,
  String? elegida,
  ValueChanged<String> cambiar,
  Color acento,
  Color suave,
) {
  final actual = opciones.where((o) => o.id == elegida).firstOrNull;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 5,
    children: [
      Text(
        titulo,
        style: const TextStyle(
          color: apagadoSaldo,
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
      LayoutBuilder(
        builder: (context, caja) => PopupMenuButton<String>(
          tooltip: titulo,
          position: PopupMenuPosition.under,
          constraints: BoxConstraints(minWidth: caja.maxWidth, maxWidth: 400),
          offset: const Offset(0, 4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          onSelected: cambiar,
          itemBuilder: (_) => [
            for (final o in opciones)
              PopupMenuItem<String>(
                value: o.id,
                child: Row(
                  spacing: 10,
                  children: [
                    iconoHuge(
                      o.icono,
                      size: 20,
                      color: o.id == elegida ? acento : tintaSaldo,
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            o.nombre,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: o.id == elegida ? acento : tintaSaldo,
                            ),
                          ),
                          if (o.saldo.isNotEmpty)
                            Text(
                              o.saldo,
                              style: const TextStyle(
                                color: apagadoSaldo,
                                fontSize: 11,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (o.id == elegida)
                      Icon(Icons.check_rounded, color: acento, size: 20),
                  ],
                ),
              ),
          ],
          child: Container(
            height: 78,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: suave,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: acento, width: 1.5),
            ),
            child: Row(
              spacing: 8,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: acento,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: iconoHuge(
                    actual?.icono ?? iconoCuenta,
                    size: 26,
                    color: Colors.white,
                  ),
                ),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        actual?.nombre ?? 'Elegir',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                        ),
                      ),
                      if (actual != null && actual.saldo.isNotEmpty)
                        Text(
                          actual.saldo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: apagadoSaldo,
                            fontSize: 13,
                          ),
                        ),
                    ],
                  ),
                ),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: acento,
                  size: 30,
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}
