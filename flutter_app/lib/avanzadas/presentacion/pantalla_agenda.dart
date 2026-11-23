import 'package:flutter/material.dart';

import '../../datos/repositorio_sqlite.dart';
import '../../dominio/fechas.dart';
import '../../dominio/identificador.dart';
import '../../dominio/importes.dart';
import '../../libros/dominio/libros.dart';
import '../../movimientos/dominio/movimiento.dart';
import '../../presentacion/formularios.dart';
import '../aplicacion/avisos_android.dart';
import '../dominio/agenda.dart';
import '../dominio/calendario.dart';

const _ciclos = {
  Ciclo.diario: 'Diaria',
  Ciclo.semanal: 'Semanal',
  Ciclo.mensual: 'Mensual',
};
const _tipos = {
  TipoMovimiento.ingreso: 'Ingreso',
  TipoMovimiento.gasto: 'Gasto',
  TipoMovimiento.transferencia: 'Transferencia',
};
typedef _Datos = ({
  List<Recurrencia> recurrencias,
  List<Recordatorio> recordatorios,
  bool permiso,
  String? errorAgenda,
});

class PantallaAgenda extends StatefulWidget {
  const PantallaAgenda({
    super.key,
    required this.repo,
    required this.libro,
    required this.cuentas,
  });
  final RepositorioSqlite repo;
  final Libro libro;
  final List<Cuenta> cuentas;
  @override
  State<PantallaAgenda> createState() => _PantallaAgendaState();
}

class _PantallaAgendaState extends State<PantallaAgenda> {
  final avisos = AvisosAndroid();
  late Future<_Datos> datos = _cargar();
  late final AppLifecycleListener _ciclo;
  String get libro => widget.libro.id;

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

  Future<_Datos> _cargar() async {
    String? errorAgenda;
    try {
      await widget.repo.procesarVencidos(fechaLocal(DateTime.now()));
    } catch (error) {
      errorAgenda = mensajeError(error);
    }
    return (
      recurrencias: await widget.repo.recurrencias(libro),
      recordatorios: await widget.repo.recordatorios(libro),
      permiso: await avisos.permitido(),
      errorAgenda: errorAgenda,
    );
  }

  void _recargar() {
    if (mounted) {
      setState(() {
        datos = _cargar();
      });
    }
  }

  Future<void> _recurrencia() async {
    final id = nuevoIdentificador();
    final cuentas = {for (final c in widget.cuentas) c.id: c.nombre};
    var cuenta = cuentas.keys.first;
    var destino = cuentas.keys.skip(1).firstOrNull;
    var tipo = TipoMovimiento.gasto;
    var ciclo = Ciclo.mensual;
    var fecha = fechaLocal(DateTime.now());
    var importe = '', comision = '', categoria = 'Otros', nota = '';
    var miembro = 'Yo', etiqueta = '', categoriaComision = 'Comisión';
    final guardado = await formulario(
      context,
      'Nueva recurrencia',
      (actualizar) => [
        opcion('Tipo de movimiento', tipo, _tipos, (v) {
          tipo = v!;
          actualizar();
        }),
        opcion('Cuenta', cuenta, cuentas, (v) {
          cuenta = v!;
          if (destino == cuenta) {
            destino = cuentas.keys.where((id) => id != cuenta).firstOrNull;
          }
          actualizar();
        }),
        if (tipo == TipoMovimiento.transferencia)
          opcion('Destino', destino, {...cuentas}..remove(cuenta), (v) {
            destino = v;
            actualizar();
          }),
        texto('Importe o cálculo', importe, (v) => importe = v),
        if (tipo == TipoMovimiento.transferencia) ...[
          texto('Comisión (opcional)', comision, (v) => comision = v),
          texto(
            'Categoría de comisión',
            categoriaComision,
            (v) => categoriaComision = v,
          ),
        ] else
          texto('Categoría', categoria, (v) => categoria = v),
        texto('Primera fecha (AAAA-MM-DD)', fecha, (v) => fecha = v),
        opcion('Repetición', ciclo, _ciclos, (v) {
          ciclo = v!;
          actualizar();
        }),
        texto('Nota', nota, (v) => nota = v),
        texto('Miembro', miembro, (v) => miembro = v),
        texto('Etiqueta', etiqueta, (v) => etiqueta = v),
      ],
      () => widget.repo.crearRecurrencia(libro, (
        id: id,
        cuenta: cuenta,
        destino: tipo == TipoMovimiento.transferencia ? destino : null,
        siguiente: validarFecha(fecha),
        ancla: int.parse(fecha.substring(8)),
        ciclo: ciclo,
        tipo: tipo,
        importe: evaluarImporte(importe),
        comision:
            tipo == TipoMovimiento.transferencia && comision.trim().isNotEmpty
            ? evaluarImporte(comision)
            : 0,
        categoria: categoria,
        nota: nota,
        miembro: miembro,
        etiqueta: etiqueta,
        categoriaComision: categoriaComision,
      ), fechaLocal(DateTime.now())),
    );
    if (guardado) _recargar();
  }

  DateTime _fechaLocal(String dia, String hora) {
    validarFecha(dia);
    if (!RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(hora)) {
      throw const FormatException('Ingresá una hora válida con formato HH:MM.');
    }
    final fecha = DateTime.parse('${dia}T$hora:00');
    if (fechaLocal(fecha) != dia || _hora(fecha) != hora) {
      throw const FormatException(
        'La hora elegida no existe en la zona horaria del dispositivo.',
      );
    }
    return fecha;
  }

  String _hora(DateTime fecha) =>
      '${fecha.hour.toString().padLeft(2, '0')}:${fecha.minute.toString().padLeft(2, '0')}';

  Future<void> _recordatorio() async {
    final id = nuevoIdentificador();
    var mensaje = '';
    final sugerencia = DateTime.now().add(const Duration(minutes: 2));
    var fecha = fechaLocal(sugerencia), hora = _hora(sugerencia);
    var dias = 0;
    final guardado = await formulario(
      context,
      'Nuevo recordatorio',
      (actualizar) => [
        texto('Mensaje', mensaje, (v) => mensaje = v),
        texto('Fecha (AAAA-MM-DD)', fecha, (v) => fecha = v),
        texto('Hora (HH:MM)', hora, (v) => hora = v),
        opcion(
          'Repetición',
          dias,
          const {0: 'Una vez', 1: 'Diaria', 7: 'Semanal'},
          (v) {
            dias = v!;
            actualizar();
          },
        ),
      ],
      () => widget.repo.crearRecordatorio(libro, (
        id: id,
        mensaje: mensaje,
        fecha: _fechaLocal(fecha, hora),
        dias: dias,
      )),
    );
    if (!guardado || !mounted) return;
    _recargar();
    try {
      await avisos.sincronizar(libro, id);
      if (!await avisos.permitido()) await avisos.solicitarPermiso();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Recordatorio guardado. Falta sincronizarlo con Android.',
            ),
            action: SnackBarAction(
              label: 'Reintentar',
              onPressed: _sincronizar,
            ),
          ),
        );
      }
    }
  }

  Future<void> _sincronizar() async {
    try {
      await avisos.sincronizar();
      await avisos.solicitarPermiso();
      _recargar();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(mensajeError(e))));
      }
    }
  }

  Future<void> _quitar({
    required String titulo,
    required String textoAviso,
    required Future<void> Function() quitar,
  }) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(titulo),
        content: Text(textoAviso),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;
    try {
      await quitar();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(mensajeError(e))));
      }
    } finally {
      _recargar();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Agenda')),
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
              title: const Text('Recurrencias'),
              trailing: TextButton(
                onPressed: widget.cuentas.isEmpty ? null : _recurrencia,
                child: const Text('Nueva recurrencia'),
              ),
            ),
            if (datos.errorAgenda case final String mensaje)
              ListTile(
                title: const Text('Recurrencias pendientes'),
                subtitle: Text(mensaje),
              ),
            if (datos.recurrencias.isEmpty)
              const ListTile(subtitle: Text('Sin recurrencias')),
            for (final r in datos.recurrencias)
              Card(
                child: ListTile(
                  title: Text(
                    '${_tipos[r.tipo]} · ${formatearImporte(r.importe)}',
                  ),
                  subtitle: Text(
                    '${_ciclos[r.ciclo]} · Próxima ${r.siguiente}',
                  ),
                  trailing: IconButton(
                    tooltip: 'Detener recurrencia',
                    icon: const Icon(Icons.stop_circle_outlined),
                    onPressed: () => _quitar(
                      titulo: 'Detener recurrencia',
                      textoAviso:
                          'Los movimientos ya guardados se conservarán.',
                      quitar: () => widget.repo.quitarRecurrencia(libro, r.id),
                    ),
                  ),
                ),
              ),
            ListTile(
              title: const Text('Recordatorios'),
              trailing: TextButton(
                onPressed: _recordatorio,
                child: const Text('Nuevo recordatorio'),
              ),
            ),
            if (!datos.permiso)
              ListTile(
                title: const Text('Notificaciones desactivadas'),
                trailing: TextButton(
                  onPressed: _sincronizar,
                  child: const Text('Activar'),
                ),
              ),
            if (datos.recordatorios.isEmpty)
              const ListTile(subtitle: Text('Sin recordatorios')),
            for (final r in datos.recordatorios)
              Card(
                child: ListTile(
                  title: Text(r.mensaje),
                  subtitle: Text(_proximo(r)),
                  trailing: IconButton(
                    tooltip: 'Quitar recordatorio',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _quitar(
                      titulo: 'Quitar recordatorio',
                      textoAviso: 'Se cancelará el aviso programado.',
                      quitar: () async {
                        await widget.repo.quitarRecordatorio(libro, r.id);
                        await avisos.cancelar(libro, r.id);
                      },
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );

  String _proximo(Recordatorio r) {
    final siguiente = proximoRecordatorio(r, DateTime.now());
    final ciclo = {0: 'Una vez', 1: 'Diaria', 7: 'Semanal'}[r.dias];
    return siguiente == null
        ? 'Vencido'
        : '${fechaLocal(siguiente)} · ${_hora(siguiente)} · $ciclo';
  }
}
