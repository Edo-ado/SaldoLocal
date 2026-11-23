import 'package:flutter/material.dart';

import '../../avanzadas/aplicacion/avisos_android.dart';
import '../../datos/repositorio_sqlite.dart';
import '../../dominio/fechas.dart';
import '../../libros/dominio/libros.dart';
import '../../movimientos/dominio/movimiento.dart';
import '../../presentacion/formularios.dart';
import '../aplicacion/integracion_android.dart';
import '../dominio/copia_v1.dart';
import '../dominio/csv_saldo.dart';

class PantallaArchivos extends StatefulWidget {
  const PantallaArchivos({super.key, required this.repo, required this.libro});
  final RepositorioSqlite repo;
  final Libro? libro;

  @override
  State<PantallaArchivos> createState() => _PantallaArchivosState();
}

class _PantallaArchivosState extends State<PantallaArchivos> {
  final integracion = IntegracionAndroid();
  bool ocupado = false;
  String? mensaje;
  bool? protegido;

  @override
  void initState() {
    super.initState();
    _consultarBloqueo();
  }

  Future<void> _consultarBloqueo() async {
    try {
      final activo = await integracion.bloqueoActivo();
      if (mounted) {
        setState(() {
          protegido = activo;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          mensaje = mensajeError(e);
        });
      }
    }
  }

  Future<void> _hacer(Future<void> Function() accion) async {
    if (ocupado) return;
    setState(() {
      ocupado = true;
      mensaje = null;
    });
    try {
      await accion();
    } catch (e) {
      if (mounted) {
        setState(() {
          mensaje = mensajeError(e);
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          ocupado = false;
        });
      }
    }
  }

  void _informar(String texto) {
    if (mounted) {
      setState(() {
        mensaje = texto;
      });
    }
  }

  Future<bool> _confirmar(
    String titulo,
    Widget contenido,
    String accion,
  ) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(titulo),
          scrollable: true,
          content: contenido,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(accion),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _exportar(String nombre, String texto) async {
    if (await integracion.exportar(nombre, texto)) {
      _informar('Archivo guardado.');
    }
  }

  Future<void> _restaurar() async {
    final texto = await integracion.elegirTexto();
    if (texto == null || !mounted) return;
    final copia = CopiaV1.leer(texto, hoy: fechaLocal(DateTime.now()));
    final confirmado = await _confirmar(
      'Restaurar copia',
      Text(
        'La copia contiene ${copia.libros} libros y ${copia.movimientos} movimientos. '
        'Al confirmar, reemplazará tus libros actuales.',
      ),
      'Restaurar',
    );
    if (!confirmado) return;
    final List<({String libro, String id})> previos;
    try {
      previos = await widget.repo.restaurarCopia(copia);
    } on ConflictoDeDatos {
      throw const FormatException(
        'La copia contiene datos duplicados o referencias inválidas. Tus datos se conservaron.',
      );
    }
    widget.repo.avisoMigracion = null;
    final avisos = AvisosAndroid();
    try {
      for (final aviso in previos) {
        await avisos.cancelar(aviso.libro, aviso.id);
      }
      await avisos.sincronizar();
    } catch (_) {
      _informar(
        'Copia restaurada. Android volverá a sincronizar los avisos al abrir la app.',
      );
      return;
    }
    _informar('Copia restaurada.');
    if (mounted) Navigator.pop(context);
  }

  Future<void> _csv() async {
    final libro = widget.libro!;
    final texto = await integracion.elegirTexto();
    if (texto == null || !mounted) return;
    final filas = leerMovimientosCsv(texto);
    if (filas.isEmpty) {
      _informar('El CSV no contiene movimientos.');
      return;
    }
    prepararCsv(filas, await widget.repo.cuentas(libro.id));
    if (!mounted) return;
    final confirmado = await _confirmar(
      'Importar CSV',
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Text('Se agregarán ${filas.length} movimientos a ${libro.nombre}.'),
          for (final fila in filas.take(8))
            Text('${fila[0]} · ${fila[1]} · ${fila[4]}'),
        ],
      ),
      'Importar',
    );
    if (!confirmado) return;
    await widget.repo.importarCsv(libro.id, filas);
    _informar('Se importaron ${filas.length} movimientos.');
  }

  Future<void> _exportarMovimientos() async {
    final libro = widget.libro!;
    final cuentas = await widget.repo.cuentas(libro.id);
    final movimientos = await widget.repo.movimientos(libro.id);
    if (!mounted) return;
    var mes = fechaLocal(DateTime.now()).substring(0, 7);
    var minimo = '', maximo = '', miembro = '', categoria = '';
    List<Movimiento> filtrar() => filtrarExportacionCsv(
      movimientos,
      mes: mes,
      minimo: minimo,
      maximo: maximo,
      miembro: miembro,
      categoria: categoria,
    );
    var seleccion = <Movimiento>[];
    final moneda = libro.moneda;
    final confirmado = await formulario(
      context,
      'Exportar CSV',
      (actualizar) {
        List<Movimiento>? vista;
        try {
          vista = filtrar();
        } on FormatException {
          /* Se explica al confirmar. */
        }
        return [
          texto('Mes (AAAA-MM)', mes, (v) {
            mes = v;
            actualizar();
          }, ayuda: 'Vacío para todos'),
          texto('Mínimo en $moneda', minimo, (v) {
            minimo = v;
            actualizar();
          }),
          texto('Máximo en $moneda', maximo, (v) {
            maximo = v;
            actualizar();
          }),
          opcion(
            'Miembro',
            miembro,
            {'': 'Todos', for (final m in movimientos) m.miembro: m.miembro},
            (v) {
              miembro = v!;
              actualizar();
            },
          ),
          opcion(
            'Categoría',
            categoria,
            {
              '': 'Todas',
              for (final m in movimientos) m.categoria: m.categoria,
            },
            (v) {
              categoria = v!;
              actualizar();
            },
          ),
          if (vista != null) ...[
            Text('${vista.length} movimientos para exportar'),
            for (final m in vista.take(6)) Text('${m.fecha} · ${m.categoria}'),
          ],
        ];
      },
      () async {
        seleccion = filtrar();
      },
    );
    if (confirmado && mounted) {
      await _exportar('movimientos.csv', exportarCsv(cuentas, seleccion));
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget opcionArchivo(
      IconData icono,
      String titulo,
      Future<void> Function() accion, {
      bool habilitado = true,
    }) => Card(
      child: ListTile(
        leading: Icon(icono),
        title: Text(titulo),
        onTap: ocupado || !habilitado ? null : () => _hacer(accion),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Archivos y privacidad')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (ocupado) const LinearProgressIndicator(),
            if (mensaje != null) ListTile(title: Text(mensaje!)),
            opcionArchivo(
              Icons.save_alt,
              'Guardar copia JSON',
              () async => _exportar(
                'saldo-local.json',
                await widget.repo.exportarCopia(),
              ),
            ),
            opcionArchivo(Icons.restore, 'Restaurar copia JSON', _restaurar),
            opcionArchivo(
              Icons.download_outlined,
              'Exportar movimientos CSV',
              _exportarMovimientos,
              habilitado: widget.libro != null,
            ),
            opcionArchivo(
              Icons.upload_file,
              'Importar movimientos CSV',
              _csv,
              habilitado: widget.libro != null,
            ),
            opcionArchivo(
              Icons.description_outlined,
              'Guardar plantilla CSV',
              () => _exportar('plantilla.csv', '${camposCsv.join(',')}\n'),
            ),
            opcionArchivo(
              Icons.lock_outline,
              protegido == true ? 'Desactivar bloqueo' : 'Activar bloqueo',
              () async {
                if (await integracion.configurarBloqueo()) {
                  await _consultarBloqueo();
                }
              },
              habilitado: protegido != null,
            ),
          ],
        ),
      ),
    );
  }
}
