import 'package:flutter/material.dart';

import '../datos/repositorio_sqlite.dart';
import '../dominio/fechas.dart';
import '../dominio/identificador.dart';
import '../dominio/importes.dart';
import '../libros/dominio/libros.dart';
import '../libros/dominio/saldos.dart';
import '../movimientos/aplicacion/operar_movimientos.dart';
import '../movimientos/dominio/movimiento.dart';
import 'formularios.dart';

typedef _Estado = ({
  RepositorioSqlite repo,
  List<Libro> libros,
  Libro? libro,
  List<Cuenta> cuentas,
  List<Movimiento> movimientos,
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
const _tiposMovimiento = {
  TipoMovimiento.ingreso: 'Ingreso',
  TipoMovimiento.gasto: 'Gasto',
  TipoMovimiento.transferencia: 'Transferencia',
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

  Future<_Estado> _cargar() async {
    final repo = _repo ??= await widget.abrir();
    final libros = await repo.libros();
    final activo = await repo.libroActivo();
    final libro =
        libros.where((l) => l.id == activo).firstOrNull ?? libros.firstOrNull;
    return (
      repo: repo,
      libros: libros,
      libro: libro,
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
    var importe = anterior == null ? '' : formatearImporte(anterior.importe);
    var comision = '';
    var categoriaComision = 'Comisión';
    var categoria = anterior?.categoria ?? 'Otros';
    var nota = anterior?.nota ?? '';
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
              opcion('Tipo de movimiento', tipo, _tiposMovimiento, (v) {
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
          texto('Importe o cálculo', importe, (v) => importe = v),
          texto('Fecha (AAAA-MM-DD)', fecha, (v) => fecha = v),
          if (transferencia) ...[
            texto('Comisión (opcional)', comision, (v) => comision = v),
            if (prestamo == null)
              texto(
                'Categoría de comisión',
                categoriaComision,
                (v) => categoriaComision = v,
              ),
          ] else
            texto('Categoría', categoria, (v) => categoria = v),
          texto('Nota', nota, (v) => nota = v),
          if (prestamo == null) ...[
            texto('Miembro', miembro, (v) => miembro = v),
            texto('Etiqueta', etiqueta, (v) => etiqueta = v),
          ],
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

  Widget _contenido(_Estado datos) {
    final libro = datos.libro;
    final saldo = Saldos(datos.cuentas, datos.movimientos, '9999-12-31');
    Patrimonio? patrimonio;
    try {
      patrimonio = saldo.patrimonio(datos.cuentas);
    } on FormatException {
      // Un total convertido fuera del rango no debe impedir editar las cuentas.
    }
    final porId = {for (final cuenta in datos.cuentas) cuenta.id: cuenta};
    return ListView(
      padding: const EdgeInsets.all(16),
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
        if (libro == null) const Text('Sin libros'),
        if (libro != null) ...[
          const SizedBox(height: 16),
          if (patrimonio == null)
            const Text('Patrimonio fuera del rango admitido')
          else
            Card(
              child: ListTile(
                title: Text(
                  'Patrimonio ${libro.moneda} ${formatearImporte(patrimonio.neto)}',
                ),
                subtitle: Text(
                  'Activos ${formatearImporte(patrimonio.activos)} · Deuda ${formatearImporte(patrimonio.deuda)}',
                ),
              ),
            ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Cuentas'),
            trailing: TextButton(
              onPressed: () => _cuenta(datos),
              child: const Text('Nueva cuenta'),
            ),
          ),
          for (final c in datos.cuentas)
            ListTile(
              contentPadding: EdgeInsets.zero,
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
                      child: Text(c.tipo == 'Por pagar' ? 'Pagar' : 'Cobrar'),
                    )
                  : null,
            ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Movimientos'),
            trailing: TextButton(
              onPressed: datos.cuentas.isEmpty
                  ? null
                  : () => _movimiento(datos),
              child: const Text('Nuevo movimiento'),
            ),
          ),
          if (datos.movimientos.isEmpty) const Text('Sin movimientos'),
          for (final m in datos.movimientos.reversed)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                '${_tiposMovimiento[m.tipo]} · ${porId[m.cuenta]!.moneda} ${formatearImporte(m.importe)}',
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
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Saldo Local Flutter')),
    body: FutureBuilder<_Estado>(
      future: _estado,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: TextButton(
              onPressed: _recargar,
              child: const Text('No se pudieron cargar los libros. Reintentar'),
            ),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        return _contenido(snapshot.requireData);
      },
    ),
  );
}
