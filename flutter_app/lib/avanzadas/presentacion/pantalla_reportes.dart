import 'package:flutter/material.dart';

import '../../dominio/fechas.dart';
import '../../dominio/importes.dart';
import '../../libros/dominio/libros.dart';
import '../../movimientos/dominio/movimiento.dart';
import '../../presentacion/formularios.dart';
import '../dominio/reportes.dart';
import '../dominio/proyeccion.dart';

const agrupaciones = {
  Agrupar.categoria: 'Categoría',
  Agrupar.cuenta: 'Cuenta',
  Agrupar.miembro: 'Miembro',
  Agrupar.etiqueta: 'Etiqueta',
};

class PantallaReportes extends StatefulWidget {
  const PantallaReportes({
    super.key,
    required this.libro,
    required this.cuentas,
    required this.movimientos,
    this.incrustada = false,
  });

  /// En una pestaña no lleva barra superior propia.
  final bool incrustada;
  final Libro libro;
  final List<Cuenta> cuentas;
  final List<Movimiento> movimientos;
  @override
  State<PantallaReportes> createState() => _PantallaReportesState();
}

class _PantallaReportesState extends State<PantallaReportes> {
  final hoy = fechaLocal(DateTime.now());
  late FiltroReporte filtro = (
    mes: hoy.substring(0, 7),
    desde: null,
    hasta: null,
    cuenta: null,
  );
  Agrupar agrupacion = Agrupar.categoria;

  Reporte _calcular(FiltroReporte f) =>
      calcularReporte(widget.cuentas, widget.movimientos, f, agrupacion, hoy);

  Future<void> _filtrar() async {
    var mes = filtro.mes ?? '';
    var desde = filtro.desde ?? '';
    var hasta = filtro.hasta ?? '';
    var cuenta = filtro.cuenta ?? '';
    String? opcional(String texto) =>
        texto.trim().isEmpty ? null : texto.trim();
    var nuevo = filtro;
    final aplicado = await formulario(
      context,
      'Filtrar reportes',
      (actualizar) => [
        texto('Mes (AAAA-MM)', mes, (v) => mes = v, ayuda: 'Vacío para todos'),
        texto('Desde (AAAA-MM-DD)', desde, (v) => desde = v),
        texto('Hasta (AAAA-MM-DD)', hasta, (v) => hasta = v),
        opcion(
          'Cuenta',
          cuenta,
          {'': 'Todas', for (final c in widget.cuentas) c.id: c.nombre},
          (v) {
            cuenta = v!;
            actualizar();
          },
        ),
      ],
      () async {
        nuevo = (
          mes: opcional(mes),
          desde: opcional(desde),
          hasta: opcional(hasta),
          cuenta: opcional(cuenta),
        );
        _calcular(nuevo);
      },
    );
    if (aplicado && mounted) {
      setState(() {
        filtro = nuevo;
      });
    }
  }

  Future<void> _proyeccion() async {
    Widget contenido;
    try {
      final valores = proyectar(widget.cuentas, widget.movimientos, hoy);
      String dinero(int monto) =>
          '${widget.libro.moneda} ${formatearImporte(monto)}';
      contenido = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: const Text('Flujo neto de los últimos 30 días'),
            subtitle: Text(dinero(valores.flujo)),
          ),
          for (final valor in valores.estimaciones.entries)
            ListTile(
              title: Text('En ${valor.key} días'),
              trailing: Text(dinero(valor.value)),
            ),
        ],
      );
    } on FormatException catch (error) {
      contenido = Text(error.message);
    }
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Proyección'),
        scrollable: true,
        content: contenido,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Reporte datos;
    try {
      datos = _calcular(filtro);
    } on FormatException catch (error) {
      return Scaffold(
        appBar: widget.incrustada
            ? null
            : AppBar(
                title: const Text('Reportes'),
                actions: [
                  IconButton(
                    tooltip: 'Filtrar reportes',
                    onPressed: _filtrar,
                    icon: const Icon(Icons.tune),
                  ),
                ],
              ),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(error.message),
              if (widget.incrustada)
                TextButton(
                  onPressed: _filtrar,
                  child: const Text('Filtrar reportes'),
                ),
            ],
          ),
        ),
      );
    }
    String dinero(int monto) =>
        '${widget.libro.moneda} ${formatearImporte(monto)}';
    final (:mes, :desde, :hasta, :cuenta) = filtro;
    final rango = desde != null || hasta != null
        ? '${desde ?? 'Inicio'} – ${hasta ?? 'Sin fecha final'}'
        : mes ?? 'Todos los meses';
    final nombres = {for (final c in widget.cuentas) c.id: c.nombre};
    return Scaffold(
      backgroundColor: widget.incrustada ? Colors.transparent : null,
      appBar: widget.incrustada
          ? null
          : AppBar(
              title: const Text('Reportes'),
              actions: [
                IconButton(
                  tooltip: 'Filtrar reportes',
                  onPressed: _filtrar,
                  icon: const Icon(Icons.tune),
                ),
              ],
            ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _proyeccion,
                icon: const Icon(Icons.trending_up),
                label: const Text('Proyección'),
              ),
              if (widget.incrustada)
                OutlinedButton.icon(
                  onPressed: _filtrar,
                  icon: const Icon(Icons.tune),
                  label: const Text('Filtrar reportes'),
                ),
            ],
          ),
          Text('$rango · ${nombres[cuenta] ?? 'Todas las cuentas'}'),
          const SizedBox(height: 12),
          opcion(
            'Agrupar por',
            agrupacion,
            agrupaciones,
            (v) => setState(() {
              agrupacion = v!;
            }),
          ),
          const SizedBox(height: 12),
          for (final (titulo, total, grupos) in [
            ('Ingresos', datos.ingresos, datos.ingresosPorGrupo),
            ('Gastos', datos.gastos, datos.gastosPorGrupo),
          ])
            Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ListTile(title: Text(titulo), subtitle: Text(dinero(total))),
                  for (final g in grupos.entries)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${g.key} · ${dinero(g.value)}'),
                          LinearProgressIndicator(
                            value: total == 0
                                ? 0
                                : (g.value / total).clamp(0, 1).toDouble(),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const ListTile(
                  title: Text('Evolución del patrimonio'),
                  subtitle: Text('Libro completo · tasas actuales'),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SizedBox(
                    height: 110,
                    child: CustomPaint(
                      painter: _Grafico(
                        datos.patrimonio,
                        Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                ),
                for (final p in datos.patrimonio)
                  ListTile(
                    dense: true,
                    title: Text(p.fecha),
                    trailing: Text(dinero(p.neto)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Grafico extends CustomPainter {
  const _Grafico(this.puntos, this.color);
  final List<PuntoPatrimonio> puntos;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    var min = puntos.first.neto;
    var max = min;
    for (final p in puntos) {
      if (p.neto < min) min = p.neto;
      if (p.neto > max) max = p.neto;
    }
    final trazo = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final curva = Path();
    for (final (i, p) in puntos.indexed) {
      final x = puntos.length == 1
          ? size.width / 2
          : 4 + i * (size.width - 8) / (puntos.length - 1);
      final y = max == min
          ? size.height / 2
          : 8 + (max - p.neto) * (size.height - 16) / (max - min);
      if (i == 0) {
        curva.moveTo(x, y);
      } else {
        curva.lineTo(x, y);
      }
      canvas.drawCircle(Offset(x, y), 3, Paint()..color = color);
    }
    canvas.drawPath(curva, trazo);
  }

  @override
  bool shouldRepaint(_Grafico oldDelegate) =>
      puntos != oldDelegate.puntos || color != oldDelegate.color;
}
