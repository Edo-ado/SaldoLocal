import '../archivos/presentacion/comprobante_campo.dart';
import '../archivos/presentacion/pantalla_archivos.dart';

import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../avanzadas/presentacion/pantalla_agenda.dart';
import '../avanzadas/presentacion/pantalla_planes.dart';
import '../avanzadas/presentacion/pantalla_reportes.dart';
import '../datos/repositorio_sqlite.dart';
import '../dominio/fechas.dart';
import '../dominio/identificador.dart';
import '../dominio/importes.dart';
import '../avanzadas/dominio/reportes.dart';
import '../libros/dominio/catalogos.dart';
import '../libros/dominio/libros.dart';
import '../libros/presentacion/pantalla_catalogos.dart';
import '../movimientos/dominio/actividad.dart';
import '../libros/dominio/saldos.dart';
import '../movimientos/aplicacion/operar_movimientos.dart';
import '../movimientos/dominio/movimiento.dart';
import '../movimientos/dominio/periodo.dart';
import 'componentes.dart';
import 'iconos.dart';
import 'selector_periodo.dart';
import 'formularios.dart';
import 'tema.dart';

typedef _Estado = ({
  RepositorioSqlite repo,
  List<Libro> libros,
  Libro? libro,
  List<Cuenta> cuentas,
  List<Movimiento> movimientos,
  String? errorAgenda,
  Map<TipoCatalogo, List<String>> catalogos,
  Map<String, String> iconos,
});

const _tiposCuenta = [
  'Efectivo',
  'Banco',
  'Crédito',
  'Virtual',
  'Inversión',
  'Por cobrar',
  'Por pagar',
];

final _pestanas = <(IconoHuge, String)>[
  (HugeIcons.strokeRoundedNote01, 'Movimientos'),
  (HugeIcons.strokeRoundedWallet02, 'Cuentas'),
  (HugeIcons.strokeRoundedPieChart01, 'Reportes'),
  (HugeIcons.strokeRoundedDashboardSquare01, 'Organizar'),
];

/// Opciones del menú Organizar y la pantalla que abre cada una.
final _menuOrganizar = <(IconoHuge, String)>[
  (HugeIcons.strokeRoundedBook02, 'Libros'),
  (HugeIcons.strokeRoundedCalculator, 'Presupuestos'),
  (HugeIcons.strokeRoundedTarget01, 'Metas'),
  (HugeIcons.strokeRoundedRepeat, 'Recurrencias'),
  (HugeIcons.strokeRoundedFolder01, 'Categorías'),
  (HugeIcons.strokeRoundedUserGroup, 'Miembros'),
  (HugeIcons.strokeRoundedTag01, 'Etiquetas'),
  (HugeIcons.strokeRoundedAlarmClock, 'Recordatorios'),
  (HugeIcons.strokeRoundedTelescope01, 'Proyección'),
  (HugeIcons.strokeRoundedFolderOpen, 'Archivos'),
];

const _fondosBaldosa = [
  Color(0xFFFFE6CA),
  Color(0xFFDCF4EF),
  Color(0xFFFFDFEA),
];

(Color, Color) _acentoTipo(TipoMovimiento tipo) => switch (tipo) {
  TipoMovimiento.gasto => (const Color(0xFF7F39B6), const Color(0xFFF4E7FB)),
  TipoMovimiento.ingreso => (const Color(0xFF126D65), const Color(0xFFDDF5EE)),
  TipoMovimiento.transferencia => (
    const Color(0xFF5845A8),
    const Color(0xFFEEEBFF),
  ),
};

class PantallaFinanzas extends StatefulWidget {
  const PantallaFinanzas({super.key, required this.abrir});
  final Future<RepositorioSqlite> Function() abrir;

  @override
  State<PantallaFinanzas> createState() => _PantallaFinanzasState();
}

class _PantallaFinanzasState extends State<PantallaFinanzas> {
  late Future<_Estado> _estado = _cargar();
  RepositorioSqlite? _repo;
  late final AppLifecycleListener _ciclo;
  String? _libroActividad;
  ModoPeriodo _modoPeriodo = ModoPeriodo.mes;
  Periodo _rango = (desde: '', hasta: '');
  final Set<String> _diasCerrados = {};
  int _pestana = 0;

  @override
  void initState() {
    super.initState();
    _ciclo = AppLifecycleListener(onResume: _recargar);
  }

  @override
  void dispose() {
    _ciclo.dispose();
    super.dispose();
  }

  Future<_Estado> _cargar() async {
    final repo = _repo ??= await widget.abrir();
    String? errorAgenda;
    try {
      await repo.procesarVencidos(fechaLocal(DateTime.now()));
    } catch (error) {
      errorAgenda = mensajeError(error);
    }
    final libros = await repo.libros();
    final activo = await repo.libroActivo();
    final libro =
        libros.where((l) => l.id == activo).firstOrNull ?? libros.firstOrNull;
    return (
      repo: repo,
      errorAgenda: errorAgenda,
      libros: libros,
      libro: libro,
      iconos: await repo.iconosLibros(),
      catalogos: libro == null
          ? <TipoCatalogo, List<String>>{}
          : await repo.catalogos(libro.id),
      cuentas: libro == null ? <Cuenta>[] : await repo.cuentas(libro.id),
      movimientos: libro == null
          ? <Movimiento>[]
          : await repo.movimientos(libro.id),
    );
  }

  void _recargar() {
    if (mounted) {
      setState(() {
        _estado = _cargar();
      });
    }
  }

  Future<void> _accion(Future<void> Function() ejecutar) async {
    try {
      await ejecutar();
      _recargar();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(mensajeError(error))));
      }
    }
  }

  Future<void> _libro(_Estado datos, {Libro? editar}) async {
    var nombre = editar?.nombre ?? '';
    var moneda = editar?.moneda ?? 'CRC';
    final id = editar?.id ?? nuevoIdentificador();
    final cambio = await formulario(
      context,
      editar == null ? 'Nuevo libro' : 'Editar libro',
      (_) => [
        texto('Nombre', nombre, (v) => nombre = v),
        if (editar == null) texto('Moneda base', moneda, (v) => moneda = v),
      ],
      () => editar == null
          ? datos.repo.crearLibro((id: id, nombre: nombre, moneda: moneda))
          : datos.repo.renombrarLibro(id, nombre),
    );
    if (cambio) {
      // Igual que la primera versión: un libro nuevo abre en Cuentas.
      if (editar == null) _pestana = 1;
      _recargar();
    }
  }

  Future<void> _elegirIcono(_Estado datos, Libro libro) async {
    final actual = datos.iconos[libro.id] ?? 'libro';
    var icono = iconosLibro.containsKey(actual) ? actual : 'libro';
    final control = TextEditingController(text: libro.nombre);
    final guardar = await showDialog<bool>(
      context: context,
      builder: (contexto) => StatefulBuilder(
        builder: (contexto, actualizar) => AlertDialog(
          title: const Text('Editar libro'),
          scrollable: true,
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 14,
              children: [
                TextField(
                  controller: control,
                  decoration: const InputDecoration(labelText: 'Nombre'),
                ),
                const Text('Ícono'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final i in iconosLibro.entries)
                      Material(
                        key: ValueKey('icono-${i.key}'),
                        color: i.key == icono
                            ? const Color(0xFFD9C7FA)
                            : const Color(0xFFF7F3FB),
                        borderRadius: BorderRadius.circular(13),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(13),
                          onTap: () => actualizar(() => icono = i.key),
                          child: SizedBox(
                            width: 48,
                            height: 48,
                            child: Center(
                              child: iconoHuge(
                                i.value,
                                size: 26,
                                color: i.key == icono
                                    ? moradoSaldo
                                    : tintaSaldo,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(contexto, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(contexto, true),
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
    final nombre = control.text;
    control.dispose();
    if (guardar != true) return;
    await _accion(() async {
      if (nombre.trim() != libro.nombre) {
        await datos.repo.renombrarLibro(libro.id, nombre);
      }
      if (icono != actual) await datos.repo.elegirIconoLibro(libro.id, icono);
    });
  }

  Widget _franjaLibros(_Estado datos) {
    Widget casilla({
      required IconoHuge icono,
      required String nombre,
      required bool activo,
      required VoidCallback alTocar,
      VoidCallback? alMantener,
      Color color = tintaSaldo,
    }) => Padding(
      padding: const EdgeInsets.only(right: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: alTocar,
        onLongPress: alMantener,
        child: Container(
          width: 72,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: activo ? const Color(0xFFF4EDFF) : null,
            border: activo ? Border.all(color: const Color(0xFFE0D2FA)) : null,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              iconoHuge(icono, size: 30, color: color),
              Text(
                nombre,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  color: color,
                  fontWeight: activo ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return SizedBox(
      height: 84,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final l in datos.libros)
            casilla(
              icono: iconoLibro(datos.iconos[l.id]),
              nombre: l.nombre,
              activo: l.id == datos.libro?.id,
              // Tocar el libro activo abre el selector de ícono.
              alTocar: () => l.id == datos.libro?.id
                  ? _elegirIcono(datos, l)
                  : _accion(() => datos.repo.seleccionarLibro(l.id)),
              alMantener: () => _elegirIcono(datos, l),
            ),
          casilla(
            icono: HugeIcons.strokeRoundedAdd01,
            nombre: 'Nuevo',
            activo: false,
            color: moradoSaldo,
            alTocar: () => _libro(datos),
          ),
        ],
      ),
    );
  }

  Future<void> _libros(_Estado datos) async {
    await showDialog<void>(
      context: context,
      builder: (contexto) => AlertDialog(
        title: const Text('Libros'),
        scrollable: true,
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final l in datos.libros)
                FilaSaldo(
                  icono: iconoLibro(datos.iconos[l.id]),
                  titulo: l.nombre,
                  detalle: l.moneda,
                  monto: l.id == datos.libro?.id ? 'Activo' : '',
                  alTocar: () {
                    Navigator.pop(contexto);
                    _accion(() => datos.repo.seleccionarLibro(l.id));
                  },
                ),
            ],
          ),
        ),
        actions: [
          if (datos.libro != null)
            TextButton(
              onPressed: () {
                Navigator.pop(contexto);
                _libro(datos, editar: datos.libro);
              },
              child: const Text('Editar libro'),
            ),
          FilledButton(
            onPressed: () {
              Navigator.pop(contexto);
              _libro(datos);
            },
            child: const Text('Nuevo libro'),
          ),
        ],
      ),
    );
  }

  Future<void> _cuenta(_Estado datos, {Cuenta? editar}) async {
    final libro = datos.libro!;
    final id = editar?.id ?? nuevoIdentificador();
    var nombre = editar?.nombre ?? '';
    var tipo = editar?.tipo ?? _tiposCuenta.first;
    var moneda = editar?.moneda ?? libro.moneda;
    var inicial = formatearImporte(editar?.saldoInicial ?? 0);
    var tasa = (editar?.tasa ?? 1).toString();
    var incluir = editar?.incluir ?? true;
    final liquidable =
        editar != null &&
        (editar.tipo == 'Por pagar' || editar.tipo == 'Por cobrar') &&
        datos.cuentas.length > 1;
    final cambio = await formulario(
      context,
      editar == null ? 'Nueva cuenta' : 'Editar cuenta',
      (actualizar) => [
        texto('Nombre', nombre, (v) => nombre = v),
        opcion(
          'Tipo de cuenta',
          tipo,
          {
            for (final t in {..._tiposCuenta, tipo}) t: t,
          },
          (v) {
            tipo = v!;
            actualizar();
          },
        ),
        texto('Moneda', moneda, (v) => moneda = v),
        texto('Saldo inicial', inicial, (v) => inicial = v),
        texto('Tasa en moneda base', tasa, (v) => tasa = v),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Incluir en patrimonio'),
          value: incluir,
          onChanged: (v) {
            incluir = v;
            actualizar();
          },
        ),
      ],
      () {
        final cuenta = (
          id: id,
          nombre: nombre,
          tipo: tipo,
          moneda: moneda,
          saldoInicial: evaluarImporte(inicial),
          tasa: double.tryParse(tasa.replaceAll(',', '.')) ?? double.nan,
          apertura: editar?.apertura ?? fechaLocal(DateTime.now()),
          incluir: incluir,
        );
        return editar == null
            ? datos.repo.crearCuenta(libro.id, cuenta)
            : datos.repo.editarCuenta(libro.id, cuenta);
      },
      extra: liquidable
          ? (contexto) => TextButton(
              onPressed: () {
                Navigator.pop(contexto, false);
                _movimiento(datos, prestamo: editar);
              },
              child: Text(
                editar.tipo == 'Por pagar' ? 'Pagar deuda' : 'Registrar cobro',
              ),
            )
          : null,
    );
    if (cambio) _recargar();
  }

  Future<void> _movimiento(
    _Estado datos, {
    Movimiento? anterior,
    Cuenta? prestamo,
    TipoMovimiento? tipoInicial,
  }) async {
    final libro = datos.libro!;
    final servicio = OperarMovimientos(datos.repo);
    final id = anterior?.id ?? nuevoIdentificador();
    final cuentas = {for (final c in datos.cuentas) c.id: c.nombre};
    final opciones = {
      for (final c in datos.cuentas.where((c) => c.id != prestamo?.id))
        c.id: c.nombre,
    };
    final contraparte =
        datos.cuentas
            .where(
              (c) =>
                  c.id != prestamo?.id &&
                  (c.tipo == 'Banco' || c.tipo == 'Efectivo'),
            )
            .firstOrNull
            ?.id ??
        opciones.keys.first;
    var tipo = anterior?.tipo ?? tipoInicial ?? TipoMovimiento.gasto;
    var origen = anterior?.cuenta ?? cuentas.keys.first;
    var destino =
        anterior?.destino ?? cuentas.keys.where((c) => c != origen).firstOrNull;
    var contrapartida = contraparte;
    var fecha = anterior?.fecha ?? fechaLocal(DateTime.now());
    var importe = anterior == null ? '' : formatearImporte(anterior.importe);
    final controlImporte = TextEditingController(text: importe);
    var comision = '';
    var categoriaComision = 'Comisión';
    var categoria = anterior?.categoria ?? 'Otros';
    final categorias = {
      ...datos.catalogos[TipoCatalogo.categoria] ?? const <String>[],
      'Alimentación',
      'Transporte',
      'Hogar',
      'Salario',
      'Comisión',
      'Otros',
      for (final m in datos.movimientos.where(
        (m) => m.tipo != TipoMovimiento.transferencia,
      ))
        if (m.categoria.isNotEmpty) m.categoria,
    };
    var nota = anterior?.nota ?? '';
    String? comprobante;
    var miembro = anterior?.miembro ?? 'Yo';
    var etiqueta = anterior?.etiqueta ?? '';
    final titulo = anterior != null
        ? 'Editar movimiento'
        : switch (prestamo?.tipo) {
            'Por pagar' => 'Pagar deuda',
            'Por cobrar' => 'Registrar cobro',
            _ => 'Registrar movimiento',
          };
    final saldos = Saldos(datos.cuentas, datos.movimientos, '9999-12-31');
    List<OpcionCuenta> opcionesCuenta(Iterable<Cuenta> lista) => [
      for (final c in lista)
        (
          id: c.id,
          nombre: c.nombre,
          icono: iconoCuentaTipo(c.tipo),
          saldo: () {
            try {
              return dineroMoneda(c.moneda, saldos.de(c.id));
            } on FormatException {
              return '';
            }
          }(),
        ),
    ];
    final cambio = await formulario(
      context,
      titulo,
      fijo: true,
      (actualizar) {
        final transferencia =
            prestamo != null || tipo == TipoMovimiento.transferencia;
        final (acento, suave) = _acentoTipo(
          prestamo != null ? TipoMovimiento.transferencia : tipo,
        );
        final hoy = fecha == fechaLocal(DateTime.now());
        Widget? etiquetaFecha;
        try {
          etiquetaFecha = Text(
            '${hoy ? 'Hoy · ' : ''}${etiquetaDiaCorta(validarFecha(fecha))}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          );
        } on FormatException {
          etiquetaFecha = Text(fecha);
        }
        final desde = selectorCuenta(
          transferencia ? 'Desde' : 'Cuenta',
          opcionesCuenta(datos.cuentas),
          origen,
          (v) {
            origen = v;
            if (origen == destino) {
              destino = cuentas.keys.where((c) => c != origen).firstOrNull;
            }
            actualizar();
          },
          acento,
          suave,
        );
        return [
          if (prestamo != null)
            Expanded(
              child: Center(
                child: selectorCuenta(
                  'Contrapartida',
                  opcionesCuenta(
                    datos.cuentas.where((c) => c.id != prestamo.id),
                  ),
                  contrapartida,
                  (v) {
                    contrapartida = v;
                    actualizar();
                  },
                  acento,
                  suave,
                ),
              ),
            )
          else ...[
            if (anterior == null)
              pestanasTipo(nombresMovimiento, tipo, (v) {
                tipo = v;
                actualizar();
              }, acento),
            if (!transferencia) ...[
              // Las categorías reciben todo el alto que sobra.
              Expanded(
                child: categoriasGrid(
                  {...categorias, categoria},
                  categoria,
                  (v) {
                    categoria = v;
                    actualizar();
                  },
                  acento,
                  suave,
                ),
              ),
              desde,
            ] else
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 6,
                      children: [
                        desplegableCuenta(
                          'Desde',
                          opcionesCuenta(datos.cuentas),
                          origen,
                          (v) {
                            origen = v;
                            if (origen == destino) {
                              destino = cuentas.keys
                                  .where((c) => c != origen)
                                  .firstOrNull;
                            }
                            actualizar();
                          },
                          acento,
                          suave,
                        ),
                        Icon(
                          Icons.arrow_downward_rounded,
                          color: acento,
                          size: 26,
                        ),
                        desplegableCuenta(
                          'Hacia',
                          opcionesCuenta(
                            datos.cuentas.where((c) => c.id != origen),
                          ),
                          destino,
                          (v) {
                            destino = v;
                            actualizar();
                          },
                          acento,
                          suave,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    var elegida = DateTime.now();
                    try {
                      elegida = DateTime.parse(validarFecha(fecha));
                    } on FormatException {
                      // El calendario abre hoy si la fecha es inválida.
                    }
                    final resultado = await showDatePicker(
                      context: context,
                      initialDate: elegida,
                      firstDate: DateTime(1),
                      lastDate: DateTime(9999, 12, 31),
                    );
                    if (resultado != null && mounted) {
                      fecha = fechaLocal(resultado);
                      actualizar();
                    }
                  },
                  icon: const Icon(Icons.calendar_month_outlined, size: 20),
                  label: etiquetaFecha,
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (contexto) => AlertDialog(
                    title: const Text('Más detalles'),
                    scrollable: true,
                    content: SizedBox(
                      width: 400,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 12,
                        children: [
                          if (transferencia) ...[
                            texto(
                              'Comisión (opcional)',
                              comision,
                              (v) => comision = v,
                              icono: Icons.receipt_long_outlined,
                            ),
                            if (prestamo == null)
                              categoriaSugerida(
                                'Categoría de comisión',
                                categoriaComision,
                                categorias,
                                (v) => categoriaComision = v,
                              ),
                          ],
                          texto('Nota', nota, (v) => nota = v),
                          ComprobanteCampo(
                            inicial: comprobante ?? anterior?.comprobante ?? '',
                            cambiar: (v) => comprobante = v,
                          ),
                          if (prestamo == null) ...[
                            categoriaSugerida(
                              'Miembro',
                              miembro,
                              datos.catalogos[TipoCatalogo.miembro] ?? const [],
                              (v) => miembro = v,
                            ),
                            categoriaSugerida(
                              'Etiqueta',
                              etiqueta,
                              datos.catalogos[TipoCatalogo.etiqueta] ??
                                  const [],
                              (v) => etiqueta = v,
                            ),
                          ],
                        ],
                      ),
                    ),
                    actions: [
                      FilledButton(
                        onPressed: () => Navigator.pop(contexto),
                        child: const Text('Listo'),
                      ),
                    ],
                  ),
                ),
                icon: const Icon(Icons.tune, size: 20),
                label: const Text('Detalles'),
              ),
            ],
          ),
          // Panel de importe con calculadora compacta.
          Container(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            decoration: BoxDecoration(
              color: suave,
              borderRadius: BorderRadius.circular(14),
              border: Border(top: BorderSide(color: acento, width: 2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                TextField(
                  controller: controlImporte,
                  keyboardType: TextInputType.none,
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Importe o cálculo',
                    hintText: '0',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  onChanged: (v) {
                    importe = v;
                    actualizar();
                  },
                ),
                _VistaImporte(expresion: importe),
                TecladoImporte(
                  controlador: controlImporte,
                  acento: acento,
                  altoTecla: ((MediaQuery.sizeOf(context).height - 660) / 4)
                      .clamp(26.0, 34.0),
                  alCambiar: () {
                    importe = controlImporte.text;
                    actualizar();
                  },
                ),
              ],
            ),
          ),
        ];
      },
      () => prestamo != null
          ? servicio.liquidar(
              libro.id,
              prestamo: prestamo.id,
              contrapartida: contrapartida,
              fecha: fecha,
              expresion: importe,
              comision: comision,
              nota: nota,
              comprobante: comprobante,
            )
          : servicio.guardar(
              libro.id,
              editar: anterior?.id,
              id: id,
              tipo: tipo,
              cuenta: origen,
              destino: destino,
              fecha: fecha,
              expresion: importe,
              comision: comision,
              categoriaComision: categoriaComision,
              categoria: categoria,
              nota: nota,
              comprobante: comprobante,
              miembro: miembro,
              etiqueta: etiqueta,
            ),
      extra: anterior == null
          ? null
          : (contexto) => TextButton(
              style: TextButton.styleFrom(foregroundColor: rosaSaldo),
              onPressed: () {
                Navigator.pop(contexto, false);
                _borrar(datos, anterior);
              },
              child: const Text('Eliminar'),
            ),
    );
    // No se libera aquí: el diálogo sigue en pantalla durante su animación de cierre.
    if (cambio) _recargar();
  }

  Future<void> _borrar(_Estado datos, Movimiento movimiento) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar movimiento'),
        content: const Text('Se recalcularán los saldos del libro.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmar == true && mounted) {
      await _accion(
        () => datos.repo.borrarMovimiento(datos.libro!.id, movimiento.id),
      );
    }
  }

  Future<void> _abrirAvanzadas(Widget pantalla) async {
    await Navigator.of(context)
        .push<void>(MaterialPageRoute(builder: (_) => pantalla));
    _recargar();
  }

  Future<void> _abrirMenu(_Estado datos, String nombre) {
    final libro = datos.libro!;
    return switch (nombre) {
      'Libros' => _libros(datos),
      'Presupuestos' || 'Metas' => _abrirAvanzadas(
        PantallaPlanes(libro: libro, cuentas: datos.cuentas, repo: datos.repo),
      ),
      'Recurrencias' || 'Recordatorios' => _abrirAvanzadas(
        PantallaAgenda(libro: libro, cuentas: datos.cuentas, repo: datos.repo),
      ),
      'Categorías' || 'Miembros' || 'Etiquetas' => _abrirAvanzadas(
        PantallaCatalogos(repo: datos.repo, libro: libro.id),
      ),
      'Proyección' => _abrirAvanzadas(
        PantallaReportes(
          libro: libro,
          cuentas: datos.cuentas,
          movimientos: datos.movimientos,
        ),
      ),
      _ => _abrirAvanzadas(PantallaArchivos(repo: datos.repo, libro: libro)),
    };
  }

  Widget _titulo(String texto, {Widget? derecha}) => Padding(
    padding: const EdgeInsets.only(bottom: 13),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            texto,
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(fontSize: 28, height: 1.15),
          ),
        ),
        ?derecha,
      ],
    ),
  );

  Widget _subtitulo(String texto, {Widget? derecha}) => Padding(
    padding: const EdgeInsets.only(top: 4, bottom: 6),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(texto, style: Theme.of(context).textTheme.titleLarge),
        ),
        ?derecha,
      ],
    ),
  );

  Widget _grupoDia(
    String dia,
    List<Movimiento> movimientos,
    String Function(int) dinero,
    Widget Function(Movimiento) fila,
  ) {
    final abierto = !_diasCerrados.contains(dia);
    var ingresos = 0, gastos = 0;
    try {
      ingresos = totalBase(movimientos, TipoMovimiento.ingreso);
      gastos = totalBase(movimientos, TipoMovimiento.gasto);
    } on FormatException {
      // Un total fuera de rango no debe impedir ver los movimientos.
    }
    return Container(
      margin: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: lineaSaldo),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() {
              if (!_diasCerrados.remove(dia)) _diasCerrados.add(dia);
            }),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
              child: Row(
                spacing: 6,
                children: [
                  AnimatedRotation(
                    turns: abierto ? 0 : -0.25,
                    duration: duracionInterfaz(context),
                    child: const Icon(
                      Icons.expand_more,
                      color: rosaSaldo,
                      size: 22,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      etiquetaDia(dia),
                      style: const TextStyle(
                        color: apagadoSaldo,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (gastos > 0)
                    Text(
                      'Gastos: ${dinero(gastos)}',
                      style: const TextStyle(color: rosaSaldo, fontSize: 13),
                    ),
                  if (gastos == 0 && ingresos > 0)
                    Text(
                      'Ingresos: ${dinero(ingresos)}',
                      style: const TextStyle(color: mentaSaldo, fontSize: 13),
                    ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: duracionInterfaz(context),
            curve: Curves.easeInOutCubic,
            alignment: Alignment.topCenter,
            child: abierto
                ? Column(
                    children: [
                      for (final m in movimientos) ...[
                        const Divider(height: 1, color: lineaSaldo),
                        fila(m),
                      ],
                    ],
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }

  Widget _pestanaMovimientos(_Estado datos) {
    final libro = datos.libro!;
    if (_libroActividad != libro.id) {
      _libroActividad = libro.id;
      _modoPeriodo = ModoPeriodo.mes;
      _rango = periodoDe(DateTime.now(), ModoPeriodo.mes);
      _diasCerrados.clear();
    }
    final periodo = buscarActividad(
      datos.movimientos,
      datos.cuentas,
      desde: _rango.desde,
      hasta: _rango.hasta,
    );
    final porDia = <String, List<Movimiento>>{};
    for (final m in periodo.reversed) {
      (porDia[m.fecha] ??= []).add(m);
    }
    final dias = porDia.keys.toList()..sort((a, b) => b.compareTo(a));
    final porId = {for (final cuenta in datos.cuentas) cuenta.id: cuenta};
    String dinero(int v) => dineroMoneda(libro.moneda, v);
    Widget panel;
    try {
      final ingresos = totalBase(periodo, TipoMovimiento.ingreso);
      final gastos = totalBase(periodo, TipoMovimiento.gasto);
      panel = PanelSaldo(
        etiqueta: 'Balance del período',
        importe: dinero(ingresos - gastos),
        divisiones: [
          ('Ingresos', dinero(ingresos)),
          ('Gastos', dinero(gastos)),
        ],
      );
    } on FormatException {
      panel = const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text('Los totales del período exceden el rango admitido.'),
      );
    }
    return [
      if (datos.repo.avisoMigracion case final String aviso)
        ListTile(leading: const Icon(Icons.info_outline), title: Text(aviso)),
      if (datos.errorAgenda case final String mensaje)
        ListTile(
          title: const Text('Recurrencias pendientes'),
          subtitle: Text(mensaje),
        ),
      _titulo(
        'Movimientos',
        derecha: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 190),
          child: OutlinedButton.icon(
            key: ValueKey(libro.id),
            icon: const Icon(Icons.calendar_month_outlined, size: 20),
            label: Text(
              etiquetaPeriodo(_rango, _modoPeriodo),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            onPressed: () async {
              final r = await elegirPeriodo(
                context,
                modo: _modoPeriodo,
                periodo: _rango,
              );
              if (r != null) {
                setState(() {
                  _modoPeriodo = r.modo;
                  _rango = r.periodo;
                });
              }
            },
          ),
        ),
      ),
      _franjaLibros(datos),
      panel,
      _subtitulo('Actividad'),
      if (dias.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Text(
            'Sin movimientos en este período.',
            style: TextStyle(color: apagadoSaldo),
          ),
        ),
      for (final dia in dias)
        _grupoDia(
          dia,
          porDia[dia]!,
          dinero,
          (m) => FilaSaldo(
            icono: switch (m.tipo) {
              TipoMovimiento.transferencia => iconoTransferencia,
              _ => iconoCategoria(m.categoria),
            },
            titulo: m.tipo == TipoMovimiento.transferencia
                ? '${porId[m.cuenta]!.nombre} → ${porId[m.destino]?.nombre ?? ''}'
                : m.categoria,
            detalle: porId[m.cuenta]!.nombre,
            compacta: true,
            monto:
                '${m.tipo == TipoMovimiento.gasto ? '−' : ''}'
                '${dineroMoneda(porId[m.cuenta]!.moneda, m.importe)}',
            tono: switch (m.tipo) {
              TipoMovimiento.gasto => TonoFila.negativo,
              TipoMovimiento.ingreso => TonoFila.positivo,
              TipoMovimiento.transferencia => TonoFila.transferencia,
            },
            alTocar: () => _movimiento(datos, anterior: m),
          ),
        ),
      const SizedBox(height: 72),
    ].asWidget(_lista);
  }

  Widget _pestanaCuentas(_Estado datos) {
    final libro = datos.libro!;
    final saldo = Saldos(datos.cuentas, datos.movimientos, '9999-12-31');
    Patrimonio? patrimonio;
    try {
      patrimonio = saldo.patrimonio(datos.cuentas);
    } on FormatException {
      // Un total convertido fuera del rango no debe impedir editar las cuentas.
    }
    return [
      _titulo('Cuentas'),
      if (patrimonio == null)
        const Text('Patrimonio fuera del rango admitido')
      else
        PanelSaldo(
          etiqueta: 'Patrimonio neto',
          importe: dineroMoneda(libro.moneda, patrimonio.neto),
          detalle:
              'Activos ${formatearImporte(patrimonio.activos)} · '
              'Deudas ${formatearImporte(patrimonio.deuda)}',
        ),
      _subtitulo(
        'Cuentas del libro',
        derecha: FilledButton.icon(
          onPressed: () => _cuenta(datos),
          icon: const Icon(Icons.add),
          label: const Text('Cuenta'),
        ),
      ),
      for (final c in datos.cuentas)
        FilaSaldo(
          icono: switch (c.tipo) {
            'Por pagar' => iconoGasto,
            'Por cobrar' => iconoIngreso,
            'Crédito' => HugeIcons.strokeRoundedCreditCard,
            'Banco' => HugeIcons.strokeRoundedBank,
            'Efectivo' => HugeIcons.strokeRoundedMoney01,
            _ => iconoCuenta,
          },
          titulo: c.nombre,
          detalle: '${c.tipo} · ${c.moneda}',
          monto: dineroMoneda(c.moneda, saldo.de(c.id)),
          alTocar: () => _cuenta(datos, editar: c),
        ),
    ].asWidget(_lista);
  }

  Widget _pestanaOrganizar(_Estado datos) => [
    _titulo('Organizar'),
    GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: MediaQuery.sizeOf(context).width >= 620 ? 3 : 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        // Alto fijo que crece con el tamaño de texto del sistema; una
        // proporción fija desbordaba el texto en pantallas de ~390 px.
        mainAxisExtent: 100 * MediaQuery.textScalerOf(context).scale(16) / 16,
      ),
      children: [
        for (final (i, (icono, nombre)) in _menuOrganizar.indexed)
          BaldosaSaldo(
            icono: icono,
            titulo: nombre,
            fondo: _fondosBaldosa[i % 3],
            alTocar: () => _abrirMenu(datos, nombre),
          ),
      ],
    ),
  ].asWidget(_lista);

  Widget _lista(List<Widget> hijos) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 760),
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
        children: hijos,
      ),
    ),
  );

  Widget _contenido(_Estado datos) {
    final libro = datos.libro;
    if (libro == null) {
      return MensajeInterfaz(
        'Sin libros',
        Icons.menu_book_outlined,
        accion: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: FilledButton(
            onPressed: () => _libro(datos),
            child: const Text('Nuevo libro'),
          ),
        ),
      );
    }
    return switch (_pestana) {
      0 => _pestanaMovimientos(datos),
      1 => _pestanaCuentas(datos),
      2 => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: PantallaReportes(
            key: ValueKey(libro.id),
            incrustada: true,
            libro: libro,
            cuentas: datos.cuentas,
            movimientos: datos.movimientos,
          ),
        ),
      ),
      _ => _pestanaOrganizar(datos),
    };
  }

  Widget _selectorLibro(_Estado datos) {
    final libro = datos.libro;
    if (libro == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(right: 14),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.45,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: const Color(0xFFF4EDFF),
            border: Border.all(color: const Color(0xFFE9DDFF)),
            borderRadius: BorderRadius.circular(24),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: libro.id,
              isDense: true,
              isExpanded: true,
              iconEnabledColor: const Color(0xFF543192),
              style: const TextStyle(
                color: Color(0xFF543192),
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
              items: [
                for (final l in datos.libros)
                  DropdownMenuItem(value: l.id, child: Text(l.nombre)),
                const DropdownMenuItem(value: '+', child: Text('Nuevo libro')),
              ],
              onChanged: (v) {
                if (v == '+') {
                  _libro(datos);
                } else if (v != null && v != libro.id) {
                  _accion(() => datos.repo.seleccionarLibro(v));
                }
              },
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<_Estado>(
    future: _estado,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Scaffold(
          appBar: AppBar(title: const MarcaSaldo()),
          body: Center(
            child: TextButton(
              onPressed: _recargar,
              child: const Text('No se pudieron cargar los libros. Reintentar'),
            ),
          ),
        );
      }
      if (snapshot.connectionState != ConnectionState.done) {
        return Scaffold(
          appBar: AppBar(title: const MarcaSaldo()),
          body: const Center(child: CircularProgressIndicator()),
        );
      }
      final datos = snapshot.requireData;
      return Scaffold(
        appBar: AppBar(
          title: const MarcaSaldo(),
          // En Movimientos los libros viven en la franja sobre el balance.
          actions: [if (_pestana != 0) _selectorLibro(datos)],
        ),
        body: SafeArea(
          top: false,
          child: TweenAnimationBuilder<double>(
            duration: duracionInterfaz(context),
            tween: Tween(begin: 0, end: 1),
            builder: (context, opacity, child) =>
                Opacity(opacity: opacity, child: child),
            child: _contenido(datos),
          ),
        ),
        floatingActionButton: datos.libro == null || _pestana != 0
            ? null
            : FloatingActionButton(
                tooltip: 'Registrar movimiento',
                shape: const CircleBorder(),
                backgroundColor: Colors.white,
                foregroundColor: moradoSaldo,
                elevation: 4,
                onPressed: () =>
                    datos.cuentas.isEmpty ? _cuenta(datos) : _movimiento(datos),
                child: const Icon(Icons.edit_outlined, size: 28),
              ),
        bottomNavigationBar: datos.libro == null
            ? null
            : NavigationBar(
                selectedIndex: _pestana,
                onDestinationSelected: (i) => setState(() {
                  _pestana = i;
                }),
                destinations: [
                  for (final (icono, nombre) in _pestanas)
                    NavigationDestination(
                      icon: iconoHuge(icono, size: 24, color: apagadoSaldo),
                      selectedIcon: iconoHuge(
                        icono,
                        size: 24,
                        color: moradoSaldo,
                      ),
                      label: nombre,
                    ),
                ],
              ),
      );
    },
  );
}

extension on List<Widget> {
  Widget asWidget(Widget Function(List<Widget>) construir) => construir(this);
}

class _VistaImporte extends StatelessWidget {
  const _VistaImporte({required this.expresion});
  final String expresion;
  @override
  Widget build(BuildContext context) {
    var salida = 'Escribí un importe o una operación';
    if (expresion.trim().isNotEmpty) {
      try {
        salida = 'Resultado: ${formatearImporte(evaluarImporte(expresion))}';
      } on FormatException {
        salida = 'Revisá la operación';
      }
    }
    return Align(
      alignment: Alignment.centerRight,
      child: ImporteAnimado(
        salida,
        estilo: const TextStyle(
          color: Color(0xFF56318F),
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
