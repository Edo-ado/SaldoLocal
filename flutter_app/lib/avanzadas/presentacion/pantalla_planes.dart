import 'package:flutter/material.dart';

import '../../datos/repositorio_sqlite.dart';
import '../../dominio/fechas.dart';
import '../../dominio/identificador.dart';
import '../../dominio/importes.dart';
import '../../libros/dominio/libros.dart';
import '../../movimientos/aplicacion/operar_movimientos.dart';
import '../../movimientos/dominio/movimiento.dart';
import '../../presentacion/formularios.dart';
import '../dominio/planes.dart';

typedef _Datos = ({
  List<Presupuesto> presupuestos,
  List<Meta> metas,
  List<Movimiento> movimientos,
});

class PantallaPlanes extends StatefulWidget {
  const PantallaPlanes({
    super.key,
    required this.repo,
    required this.libro,
    required this.cuentas,
  });
  final RepositorioSqlite repo;
  final Libro libro;
  final List<Cuenta> cuentas;

  @override
  State<PantallaPlanes> createState() => _PantallaPlanesState();
}

class _PantallaPlanesState extends State<PantallaPlanes> {
  late Future<_Datos> datos = _cargar();
  String get libro => widget.libro.id;
  Future<_Datos> _cargar() async => (
    presupuestos: await widget.repo.presupuestos(libro),
    metas: await widget.repo.metas(libro),
    movimientos: await widget.repo.movimientos(libro),
  );

  void _recargar() {
    if (mounted) {
      setState(() {
        datos = _cargar();
      });
    }
  }

  Future<void> _presupuesto(
    List<Movimiento> movimientos, [
    Presupuesto? anterior,
  ]) async {
    final ahora = DateTime.now();
    var nombre = anterior?.nombre ?? '';
    var limite = anterior == null ? '' : formatearImporte(anterior.limite);
    var inicio =
        anterior?.inicio ?? fechaLocal(DateTime(ahora.year, ahora.month));
    var fin =
        anterior?.fin ?? fechaLocal(DateTime(ahora.year, ahora.month + 1, 0));
    var periodo = anterior?.periodo ?? PeriodoPresupuesto.fijo;
    var categoria = anterior?.categoria ?? '';
    var acumular = anterior?.acumular ?? false;
    var excluir = anterior?.excluir ?? false;
    final id = anterior?.id ?? nuevoIdentificador();
    final guardado = await formulario(
      context,
      anterior == null ? 'Nuevo presupuesto' : 'Editar presupuesto',
      (actualizar) => [
        texto('Nombre', nombre, (v) => nombre = v),
        texto('Límite en ${widget.libro.moneda}', limite, (v) => limite = v),
        opcion(
          'Período',
          periodo,
          const {
            PeriodoPresupuesto.fijo: 'Fechas fijas',
            PeriodoPresupuesto.semanal: 'Semanal',
            PeriodoPresupuesto.mensual: 'Mensual',
          },
          (v) {
            periodo = v!;
            actualizar();
          },
        ),
        texto('Desde (AAAA-MM-DD)', inicio, (v) => inicio = v),
        if (periodo == PeriodoPresupuesto.fijo)
          texto('Hasta (AAAA-MM-DD)', fin, (v) => fin = v),
        categoriaSugerida(
          'Categoría (vacío para todas)',
          categoria,
          movimientos
              .where((m) => m.tipo == TipoMovimiento.gasto)
              .map((m) => m.categoria)
              .toSet(),
          (v) => categoria = v,
        ),
        opcion(
          'Filtro de categoría',
          excluir,
          const {false: 'Incluir', true: 'Excluir'},
          (v) {
            excluir = v!;
            actualizar();
          },
        ),
        if (periodo != PeriodoPresupuesto.fijo)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Acumular saldo'),
            value: acumular,
            onChanged: (v) {
              acumular = v;
              actualizar();
            },
          ),
      ],
      () => widget.repo.guardarPresupuesto(libro, (
        id: id,
        nombre: nombre,
        limite: evaluarImporte(limite),
        inicio: inicio,
        fin: periodo == PeriodoPresupuesto.fijo ? fin : inicio,
        categoria: categoria.trim().isEmpty ? null : categoria.trim(),
        excluir: excluir,
        periodo: periodo,
        acumular: acumular,
      ), editar: anterior != null),
    );
    if (guardado) _recargar();
  }

  Future<void> _meta() async {
    final id = nuevoIdentificador();
    var nombre = '', objetivo = '';
    var fin = fechaLocal(DateTime.now());
    var cuenta = widget.cuentas.first.id;
    var plan = PlanMeta.libre;
    final guardado = await formulario(
      context,
      'Nueva meta',
      (actualizar) => [
        texto('Nombre', nombre, (v) => nombre = v),
        texto('Objetivo en moneda de destino', objetivo, (v) => objetivo = v),
        opcion(
          'Cuenta destino',
          cuenta,
          {for (final c in widget.cuentas) c.id: '${c.nombre} · ${c.moneda}'},
          (v) {
            cuenta = v!;
            actualizar();
          },
        ),
        texto('Fecha objetivo (AAAA-MM-DD)', fin, (v) => fin = v),
        opcion(
          'Plan',
          plan,
          const {
            PlanMeta.libre: 'Libre',
            PlanMeta.semanal: 'Semanal',
            PlanMeta.semanas52: '52 semanas',
          },
          (v) {
            plan = v!;
            actualizar();
          },
        ),
      ],
      () => widget.repo.crearMeta(libro, (
        id: id,
        nombre: nombre,
        cuenta: cuenta,
        objetivo: evaluarImporte(objetivo),
        fin: fin,
        plan: plan,
      )),
    );
    if (guardado) _recargar();
  }

  Future<void> _aportar(Meta meta) async {
    final id = nuevoIdentificador();
    final origenes = {
      for (final c in widget.cuentas.where((c) => c.id != meta.cuenta))
        c.id: c.nombre,
    };
    var origen = origenes.keys.first;
    var monto = '', comision = '';
    var fecha = fechaLocal(DateTime.now());
    final guardado = await formulario(
      context,
      'Aportar a ${meta.nombre}',
      (actualizar) => [
        opcion('Cuenta de origen', origen, origenes, (v) {
          origen = v!;
          actualizar();
        }),
        texto('Importe o cálculo', monto, (v) => monto = v),
        texto('Comisión (opcional)', comision, (v) => comision = v),
        texto('Fecha (AAAA-MM-DD)', fecha, (v) => fecha = v),
      ],
      () => OperarMovimientos(widget.repo).guardar(
        libro,
        id: id,
        tipo: TipoMovimiento.transferencia,
        cuenta: origen,
        destino: meta.cuenta,
        fecha: fecha,
        expresion: monto,
        comision: comision,
        meta: meta.id,
      ),
    );
    if (guardado) _recargar();
  }

  Widget _presupuestoFila(Presupuesto p, _Datos datos) {
    try {
      final e = estadoPresupuesto(
        p,
        datos.movimientos,
        fechaLocal(DateTime.now()),
      );
      return ListTile(
        title: Text(p.nombre),
        subtitle: Text(
          '${e.ventana.inicio} – ${e.ventana.fin}\nGastado ${formatearImporte(e.gastado)} · Límite ${formatearImporte(e.asignado)}',
        ),
        trailing: Text('Disponible\n${formatearImporte(e.disponible)}'),
        onTap: () => _presupuesto(datos.movimientos, p),
      );
    } on FormatException catch (error) {
      return ListTile(
        title: Text(p.nombre),
        subtitle: Text(error.message),
        onTap: () => _presupuesto(datos.movimientos, p),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Presupuestos y metas')),
    body: FutureBuilder<_Datos>(
      future: datos,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: TextButton(
              onPressed: _recargar,
              child: const Text('Reintentar'),
            ),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final datos = snapshot.requireData;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ListTile(
              title: Text('Presupuestos · ${widget.libro.moneda}'),
              trailing: TextButton(
                onPressed: () => _presupuesto(datos.movimientos),
                child: const Text('Nuevo presupuesto'),
              ),
            ),
            if (datos.presupuestos.isEmpty)
              const ListTile(subtitle: Text('Sin presupuestos')),
            for (final p in datos.presupuestos)
              Card(child: _presupuestoFila(p, datos)),
            ListTile(
              title: const Text('Metas de ahorro'),
              trailing: TextButton(
                onPressed: widget.cuentas.isEmpty ? null : _meta,
                child: const Text('Nueva meta'),
              ),
            ),
            if (datos.metas.isEmpty)
              const ListTile(subtitle: Text('Sin metas')),
            for (final m in datos.metas)
              Card(child: _metaFila(m, datos.movimientos)),
          ],
        );
      },
    ),
  );

  Widget _metaFila(Meta meta, List<Movimiento> movimientos) {
    final monto = aportado(meta, movimientos);
    final moneda = widget.cuentas
        .singleWhere((c) => c.id == meta.cuenta)
        .moneda;
    final pauta = pautaMeta(meta, DateTime.now());
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Text(meta.nombre, style: Theme.of(context).textTheme.titleMedium),
          Text(
            '$moneda ${formatearImporte(monto)} de ${formatearImporte(meta.objetivo)}',
          ),
          LinearProgressIndicator(
            value: (monto / meta.objetivo).clamp(0, 1).toDouble(),
          ),
          if (pauta != null)
            Text(
              meta.plan == PlanMeta.semanas52
                  ? '${formatearImporte(pauta)} de incremento semanal'
                  : '${formatearImporte(pauta)} por semana',
            ),
          if (widget.cuentas.length > 1)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => _aportar(meta),
                child: const Text('Aportar'),
              ),
            ),
        ],
      ),
    );
  }
}
