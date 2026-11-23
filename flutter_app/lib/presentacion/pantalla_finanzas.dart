import '../archivos/presentacion/comprobante_campo.dart';
import '../archivos/presentacion/pantalla_archivos.dart';

import 'package:flutter/material.dart';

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
import 'componentes.dart';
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
  String _mes = '';
  String _busqueda = '';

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
    if (cambio) _recargar();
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
    );
    if (cambio) _recargar();
  }

  Future<void> _movimiento(
    _Estado datos, {
    Movimiento? anterior,
    Cuenta? prestamo,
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
    var tipo = anterior?.tipo ?? TipoMovimiento.gasto;
    var origen = anterior?.cuenta ?? cuentas.keys.first;
    var destino =
        anterior?.destino ?? cuentas.keys.where((c) => c != origen).firstOrNull;
    var contrapartida = contraparte;
    var fecha = anterior?.fecha ?? fechaLocal(DateTime.now());
    var revisionFecha = 0;
    var mostrarDetalles =
        anterior?.nota.isNotEmpty == true ||
        anterior?.etiqueta.isNotEmpty == true ||
        anterior?.comprobante.isNotEmpty == true;
    var importe = anterior == null ? '' : formatearImporte(anterior.importe);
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
            _ => 'Nuevo movimiento',
          };
    final cambio = await formulario(
      context,
      titulo,
      (actualizar) {
        final transferencia =
            prestamo != null || tipo == TipoMovimiento.transferencia;
        return [
          if (prestamo != null)
            opcion('Contrapartida', contrapartida, opciones, (v) {
              contrapartida = v!;
              actualizar();
            })
          else ...[
            if (anterior == null)
              opcion('Tipo de movimiento', tipo, nombresMovimiento, (v) {
                tipo = v!;
                actualizar();
              }),
            opcion('Cuenta', origen, cuentas, (v) {
              origen = v!;
              if (origen == destino) {
                destino = cuentas.keys.where((c) => c != origen).firstOrNull;
              }
              actualizar();
            }),
            if (transferencia)
              opcion('Destino', destino, {...cuentas}..remove(origen), (v) {
                destino = v;
                actualizar();
              }),
          ],
          texto(
            'Importe o cálculo',
            importe,
            (v) {
              importe = v;
              actualizar();
            },
            icono: Icons.calculate_outlined,
            ayuda: 'Ej. 1250 + 500',
          ),
          _VistaImporte(expresion: importe),
          texto(
            'Fecha (AAAA-MM-DD)',
            fecha,
            (v) => fecha = v,
            clave: ValueKey(revisionFecha),
            accesorio: IconButton(
              tooltip: 'Elegir fecha',
              icon: const Icon(Icons.calendar_month_outlined),
              onPressed: () async {
                final ahora = DateTime.now();
                DateTime elegida = ahora;
                try {
                  elegida = DateTime.parse(validarFecha(fecha));
                } on FormatException {
                  // El calendario abre en la fecha actual si la entrada está incompleta.
                }
                final resultado = await showDatePicker(
                  context: context,
                  initialDate: elegida,
                  firstDate: DateTime(1),
                  lastDate: DateTime(9999, 12, 31),
                );
                if (resultado != null && mounted) {
                  fecha = fechaLocal(resultado);
                  revisionFecha++;
                  actualizar();
                }
              },
            ),
          ),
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
          ] else
            categoriaSugerida(
              'Categoría',
              categoria,
              categorias,
              (v) => categoria = v,
            ),
          OutlinedButton.icon(
            onPressed: () {
              mostrarDetalles = !mostrarDetalles;
              actualizar();
            },
            icon: Icon(mostrarDetalles ? Icons.expand_less : Icons.expand_more),
            label: Text(mostrarDetalles ? 'Ocultar detalles' : 'Más detalles'),
          ),
          AnimatedSize(
            duration: duracionInterfaz(context),
            curve: Curves.easeInOutCubic,
            alignment: Alignment.topCenter,
            child: mostrarDetalles
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: [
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
                          datos.catalogos[TipoCatalogo.etiqueta] ?? const [],
                          (v) => etiqueta = v,
                        ),
                      ],
                    ],
                  )
                : const SizedBox(width: double.infinity),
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
    );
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

  Widget _contenido(_Estado datos) {
    final libro = datos.libro;
    if (_libroActividad != libro?.id) {
      _libroActividad = libro?.id;
      _mes = fechaLocal(DateTime.now()).substring(0, 7);
      _busqueda = '';
    }
    final periodo = buscarActividad(
      datos.movimientos,
      datos.cuentas,
      mes: _mes,
    );
    final visibles = buscarActividad(
      periodo,
      datos.cuentas,
      busqueda: _busqueda,
    );
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final saldo = Saldos(datos.cuentas, datos.movimientos, '9999-12-31');
    Patrimonio? patrimonio;
    try {
      patrimonio = saldo.patrimonio(datos.cuentas);
    } on FormatException {
      // Un total convertido fuera del rango no debe impedir editar las cuentas.
    }
    final porId = {for (final cuenta in datos.cuentas) cuenta.id: cuenta};
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            Row(
              children: [
                if (libro != null)
                  Expanded(
                    child: opcion(
                      'Libro activo',
                      libro.id,
                      {for (final l in datos.libros) l.id: l.nombre},
                      (v) {
                        if (v != null) {
                          _accion(() => datos.repo.seleccionarLibro(v));
                        }
                      },
                    ),
                  ),
                if (libro != null)
                  IconButton(
                    tooltip: 'Editar libro',
                    onPressed: () => _libro(datos, editar: libro),
                    icon: const Icon(Icons.edit),
                  ),
                TextButton.icon(
                  onPressed: () => _libro(datos),
                  icon: const Icon(Icons.add),
                  label: const Text('Nuevo libro'),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.folder_open),
                label: const Text('Archivos y privacidad'),
                onPressed: () => _abrirAvanzadas(
                  PantallaArchivos(repo: datos.repo, libro: libro),
                ),
              ),
            ),
            if (datos.repo.avisoMigracion case final String aviso)
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: Text(aviso),
              ),
            if (libro == null)
              const MensajeInterfaz('Sin libros', Icons.menu_book_outlined),
            if (libro != null) ...[
              if (datos.errorAgenda case final String mensaje)
                ListTile(
                  title: const Text('Recurrencias pendientes'),
                  subtitle: Text(mensaje),
                ),
              const SizedBox(height: 16),
              if (patrimonio == null)
                const Text('Patrimonio fuera del rango admitido')
              else
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: LinearGradient(
                      colors: [
                        colores.primaryContainer,
                        colores.secondaryContainer,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        Row(
                          spacing: 10,
                          children: [
                            const IconoSuave(Icons.stacked_line_chart_rounded),
                            Flexible(
                              child: Text(
                                'Patrimonio',
                                style: tema.textTheme.titleMedium,
                              ),
                            ),
                          ],
                        ),
                        ImporteAnimado(
                          '${libro.moneda} ${formatearImporte(patrimonio.neto)}',
                          estilo: tema.textTheme.headlineSmall?.copyWith(
                            color: colores.onPrimaryContainer,
                          ),
                        ),
                        Wrap(
                          spacing: 16,
                          runSpacing: 4,
                          children: [
                            Text(
                              'Activos ${formatearImporte(patrimonio.activos)}',
                            ),
                            Text('Deuda ${formatearImporte(patrimonio.deuda)}'),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 4),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    OutlinedButton.icon(
                      icon: const Icon(Icons.bar_chart),
                      label: const Text('Reportes'),
                      onPressed: () => _abrirAvanzadas(
                        PantallaReportes(
                          libro: libro,
                          cuentas: datos.cuentas,
                          movimientos: datos.movimientos,
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.flag_outlined),
                      label: const Text('Presupuestos y metas'),
                      onPressed: () => _abrirAvanzadas(
                        PantallaPlanes(
                          libro: libro,
                          cuentas: datos.cuentas,
                          repo: datos.repo,
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.event_outlined),
                      label: const Text('Agenda'),
                      onPressed: () => _abrirAvanzadas(
                        PantallaAgenda(
                          libro: libro,
                          cuentas: datos.cuentas,
                          repo: datos.repo,
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.label_outline),
                      label: const Text('Catálogos'),
                      onPressed: () => _abrirAvanzadas(
                        PantallaCatalogos(repo: datos.repo, libro: libro.id),
                      ),
                    ),
                  ],
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Cuentas', style: tema.textTheme.titleMedium),
                trailing: TextButton(
                  onPressed: () => _cuenta(datos),
                  child: const Text('Nueva cuenta'),
                ),
              ),
              for (final c in datos.cuentas)
                Card(
                  child: ListTile(
                    leading: const IconoSuave(
                      Icons.account_balance_wallet_outlined,
                    ),
                    title: Text(c.nombre),
                    subtitle: Text(
                      '${c.moneda} ${formatearImporte(saldo.de(c.id))} · ${c.tipo}',
                    ),
                    onTap: () => _cuenta(datos, editar: c),
                    trailing:
                        (c.tipo == 'Por pagar' || c.tipo == 'Por cobrar') &&
                            datos.cuentas.length > 1
                        ? TextButton(
                            onPressed: () => _movimiento(datos, prestamo: c),
                            child: Text(
                              c.tipo == 'Por pagar' ? 'Pagar' : 'Cobrar',
                            ),
                          )
                        : null,
                  ),
                ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Movimientos', style: tema.textTheme.titleMedium),
                trailing: TextButton(
                  onPressed: datos.cuentas.isEmpty
                      ? null
                      : () => _movimiento(datos),
                  child: const Text('Nuevo movimiento'),
                ),
              ),
              Column(
                key: ValueKey(libro.id),
                spacing: 8,
                children: [
                  texto(
                    'Mes de movimientos (AAAA-MM)',
                    _mes,
                    (v) => setState(() {
                      _mes = v;
                    }),
                    ayuda: 'Vacío para todos los meses',
                  ),
                  texto(
                    'Buscar movimientos',
                    _busqueda,
                    (v) => setState(() {
                      _busqueda = v;
                    }),
                    icono: Icons.search,
                  ),
                  _TotalesPeriodo(periodo: periodo, moneda: libro.moneda),
                ],
              ),
              if (visibles.isEmpty)
                const MensajeInterfaz(
                  'Sin movimientos',
                  Icons.receipt_long_outlined,
                ),
              for (final m in visibles.reversed)
                Card(
                  child: ListTile(
                    leading: switch (m.tipo) {
                      TipoMovimiento.ingreso => IconoSuave(
                        Icons.south_west_rounded,
                        fondo: colores.secondaryContainer,
                        color: colores.onSecondaryContainer,
                      ),
                      TipoMovimiento.gasto => IconoSuave(
                        Icons.north_east_rounded,
                        fondo: colores.tertiaryContainer,
                        color: colores.onTertiaryContainer,
                      ),
                      TipoMovimiento.transferencia => const IconoSuave(
                        Icons.swap_horiz_rounded,
                      ),
                    },
                    title: Text(
                      '${nombresMovimiento[m.tipo]} · ${porId[m.cuenta]!.moneda} ${formatearImporte(m.importe)}',
                    ),
                    subtitle: Text(
                      '${m.fecha} · ${m.categoria}\n'
                      '${porId[m.cuenta]!.nombre}'
                      '${m.destino == null ? '' : ' → ${porId[m.destino]!.nombre}'}',
                    ),
                    onTap: () => _movimiento(datos, anterior: m),
                    trailing: IconButton(
                      tooltip: 'Eliminar movimiento',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _borrar(datos, m),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Saldo Local Flutter')),
    body: SafeArea(
      top: false,
      child: FutureBuilder<_Estado>(
        future: _estado,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: TextButton(
                onPressed: _recargar,
                child: const Text(
                  'No se pudieron cargar los libros. Reintentar',
                ),
              ),
            );
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          return TweenAnimationBuilder<double>(
            duration: duracionInterfaz(context),
            tween: Tween(begin: 0, end: 1),
            builder: (context, opacity, child) =>
                Opacity(opacity: opacity, child: child),
            child: _contenido(snapshot.requireData),
          );
        },
      ),
    ),
  );
}

class _VistaImporte extends StatelessWidget {
  const _VistaImporte({required this.expresion});
  final String expresion;
  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    var salida = 'Escribí un importe o una operación';
    if (expresion.trim().isNotEmpty) {
      try {
        salida = 'Resultado: ${formatearImporte(evaluarImporte(expresion))}';
      } on FormatException {
        salida = 'Revisá la operación';
      }
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colores.secondaryContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: ImporteAnimado(
          salida,
          estilo: TextStyle(color: colores.onSecondaryContainer),
        ),
      ),
    );
  }
}

class _TotalesPeriodo extends StatelessWidget {
  const _TotalesPeriodo({required this.periodo, required this.moneda});
  final List<Movimiento> periodo;
  final String moneda;
  @override
  Widget build(BuildContext context) {
    try {
      final ingresos = formatearImporte(
        totalBase(periodo, TipoMovimiento.ingreso),
      );
      final gastos = formatearImporte(totalBase(periodo, TipoMovimiento.gasto));
      return Wrap(
        spacing: 12,
        runSpacing: 4,
        children: [
          Text('Ingresos $moneda $ingresos'),
          Text('Gastos $moneda $gastos'),
        ],
      );
    } on FormatException {
      return const Text('Los totales del período exceden el rango admitido.');
    }
  }
}
