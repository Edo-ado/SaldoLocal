import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../archivos/dominio/copia_v1.dart';
import '../archivos/dominio/csv_saldo.dart';
import '../avanzadas/dominio/calendario.dart';
import '../avanzadas/dominio/planes.dart';
import '../avanzadas/dominio/agenda.dart';
import '../dominio/fechas.dart';
import '../dominio/importes.dart';
import '../dominio/identificador.dart';
import '../libros/dominio/catalogos.dart';
import '../libros/dominio/libros.dart';
import '../movimientos/aplicacion/operar_movimientos.dart';
import '../movimientos/dominio/movimiento.dart';

part 'repositorio_avanzado.dart';
part 'repositorio_archivos.dart';

class RepositorioSqlite implements RepositorioLibros, RepositorioMovimientos {
  RepositorioSqlite(this._db);
  final Database _db;
  String? avisoMigracion;

  Future<void> _escribir(Future<void> Function(Transaction) accion) async {
    try {
      await _db.transaction(accion);
    } on DatabaseException catch (error) {
      if (error.isUniqueConstraintError() ||
          (error.getResultCode() ?? 0) & 255 == 19) {
        throw const ConflictoDeDatos();
      }
      rethrow;
    }
  }

  String _nombre(String valor) {
    final nombre = valor.trim();
    if (nombre.isEmpty) throw const FormatException('Escribí un nombre.');
    return nombre;
  }

  String _moneda(String valor) {
    final moneda = valor.trim().toUpperCase();
    if (!RegExp(r'^[A-Z]{3}$').hasMatch(moneda)) {
      throw const FormatException('Usá un código de moneda de tres letras.');
    }
    return moneda;
  }

  @override
  Future<void> crearLibro(Libro libro) => _escribir((tx) async {
    await tx.insert('libros', {
      'id': libro.id,
      'nombre': _nombre(libro.nombre),
      'moneda': _moneda(libro.moneda),
    });
    for (final categoria in [
      'Alimentación',
      'Transporte',
      'Hogar',
      'Salario',
      'Comisión',
      'Otros',
    ]) {
      await tx.insert('catalogos', {
        'libro': libro.id,
        'tipo': 'categoria',
        'nombre': categoria,
      });
    }
    await tx.insert('catalogos', {
      'libro': libro.id,
      'tipo': 'miembro',
      'nombre': 'Yo',
    });
    await _seleccionar(tx, libro.id);
  });

  @override
  Future<List<Libro>> libros() async => [
    for (final r in await _db.query('libros', orderBy: 'nombre,id'))
      (
        id: r['id'] as String,
        nombre: r['nombre'] as String,
        moneda: r['moneda'] as String,
      ),
  ];

  /// Íconos elegidos por la persona para cada libro (id de libro → ícono).
  Future<Map<String, String>> iconosLibros() async => {
    for (final r in await _db.query('iconos_libro'))
      r['libro'] as String: r['icono'] as String,
  };

  Future<void> elegirIconoLibro(String libro, String icono) =>
      _escribir((tx) async {
        await tx.insert('iconos_libro', {
          'libro': libro,
          'icono': icono,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      });

  @override
  Future<String?> libroActivo() async {
    final seleccion = await _db.query('seleccion', columns: ['libro']);
    if (seleccion.isNotEmpty) return seleccion.single['libro'] as String;
    final anteriores = await _db.query(
      'libros',
      columns: ['id'],
      orderBy: 'nombre,id',
      limit: 1,
    );
    return anteriores.isEmpty ? null : anteriores.single['id'] as String;
  }

  Future<void> _seleccionar(Transaction tx, String id) async {
    await tx.insert('seleccion', {
      'unica': 1,
      'libro': id,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> seleccionarLibro(String id) =>
      _escribir((tx) => _seleccionar(tx, id));

  @override
  Future<void> renombrarLibro(String id, String nombre) =>
      _escribir((tx) async {
        final filas = await tx.update(
          'libros',
          {'nombre': _nombre(nombre)},
          where: 'id=?',
          whereArgs: [id],
        );
        if (filas != 1) throw const ConflictoDeDatos();
      });

  @override
  Future<void> crearCuenta(String libro, Cuenta cuenta) =>
      _guardarCuenta(libro, cuenta, editar: false);

  @override
  Future<void> editarCuenta(String libro, Cuenta cuenta) =>
      _guardarCuenta(libro, cuenta, editar: true);

  Future<void> _guardarCuenta(
    String libro,
    Cuenta c, {
    required bool editar,
  }) => _escribir((tx) async {
    final libros = await tx.query(
      'libros',
      columns: ['moneda'],
      where: 'id=?',
      whereArgs: [libro],
    );
    if (libros.isEmpty) throw const ConflictoDeDatos();
    final codigo = _moneda(c.moneda);
    final tasa = codigo == libros.single['moneda'] ? 1.0 : validarTasa(c.tasa);
    final valores = <String, Object?>{
      'nombre': _nombre(c.nombre),
      'moneda': codigo,
      'tasa': tasa,
      'tipo': c.tipo,
      'inicial': !editar && c.tipo == 'Por pagar'
          ? -c.saldoInicial.abs()
          : c.saldoInicial,
      'incluir': c.incluir ? 1 : 0,
    };
    if (editar) {
      final anterior = await tx.query(
        'cuentas',
        columns: ['moneda'],
        where: 'libro=? AND id=?',
        whereArgs: [libro, c.id],
      );
      if (anterior.isEmpty) throw const ConflictoDeDatos();
      if (anterior.single['moneda'] != codigo) {
        final actividad = await tx.rawQuery(
          'SELECT 1 FROM movimientos WHERE libro=? AND (cuenta=? OR destino=?) '
          'UNION ALL SELECT 1 FROM metas WHERE libro=? AND cuenta=? LIMIT 1',
          [libro, c.id, c.id, libro, c.id],
        );
        if (actividad.isNotEmpty) {
          throw const FormatException(
            'La cuenta ya tiene actividad. Creá otra para la nueva moneda.',
          );
        }
      }
      await tx.update(
        'cuentas',
        valores,
        where: 'libro=? AND id=?',
        whereArgs: [libro, c.id],
      );
    } else {
      await tx.insert('cuentas', {
        ...valores,
        'libro': libro,
        'id': c.id,
        'apertura': validarFecha(c.apertura),
      });
    }
    await tx.update(
      'cuentas',
      {'tasa': tasa},
      where: 'libro=? AND moneda=?',
      whereArgs: [libro, codigo],
    );
  });

  Future<List<Cuenta>> _cuentas(DatabaseExecutor db, String libro) async => [
    for (final r in await db.query(
      'cuentas',
      where: 'libro=?',
      whereArgs: [libro],
      orderBy: 'nombre,id',
    ))
      (
        id: r['id'] as String,
        nombre: r['nombre'] as String,
        moneda: r['moneda'] as String,
        saldoInicial: r['inicial'] as int,
        tasa: r['tasa'] as double,
        tipo: r['tipo'] as String,
        apertura: r['apertura'] as String,
        incluir: r['incluir'] == 1,
      ),
  ];

  @override
  Future<List<Cuenta>> cuentas(String libro) => _cuentas(_db, libro);

  Map<String, Object?> _valores(String libro, Movimiento m) => {
    'libro': libro,
    'id': m.id,
    'tipo': m.tipo.name,
    'cuenta': m.cuenta,
    'destino': m.destino,
    'importe': m.importe,
    'recibido': m.recibido,
    'tasa': validarTasa(m.tasa),
    'tasa_destino': m.tasaDestino == null ? null : validarTasa(m.tasaDestino!),
    'categoria': m.categoria,
    'fecha': validarFecha(m.fecha),
    'miembro': m.miembro,
    'etiqueta': m.etiqueta,
    'nota': m.nota,
    'comprobante': m.comprobante,
    'meta': m.meta,
  };

  Movimiento _leer(Map<String, Object?> r) => Movimiento(
    id: r['id'] as String,
    tipo: TipoMovimiento.values.byName(r['tipo'] as String),
    cuenta: r['cuenta'] as String,
    fecha: r['fecha'] as String,
    importe: r['importe'] as int,
    tasa: r['tasa'] as double,
    categoria: r['categoria'] as String,
    destino: r['destino'] as String?,
    recibido: r['recibido'] as int?,
    tasaDestino: r['tasa_destino'] as double?,
    miembro: r['miembro'] as String,
    etiqueta: r['etiqueta'] as String,
    nota: r['nota'] as String,
    comprobante: r['comprobante'] as String,
    meta: r['meta'] as String?,
  );

  @override
  Future<void> agregar(String libro, List<Movimiento> movimientos) =>
      _escribir((tx) async {
        for (final m in movimientos) {
          await tx.insert('movimientos', _valores(libro, m));
        }
      });

  @override
  Future<List<Movimiento>> movimientos(String libro) async => (await _db.query(
    'movimientos',
    where: 'libro=?',
    whereArgs: [libro],
    orderBy: 'fecha,rowid',
  )).map(_leer).toList();

  @override
  Future<void> guardarMovimiento(
    String libro,
    String? editar,
    List<Movimiento> Function(List<Cuenta>, Movimiento?) preparar,
  ) => _escribir((tx) async {
    Movimiento? previo;
    if (editar != null) {
      final filas = await tx.query(
        'movimientos',
        where: 'libro=? AND id=?',
        whereArgs: [libro, editar],
      );
      if (filas.isEmpty) throw const ConflictoDeDatos();
      previo = _leer(filas.single);
    }
    final registros = preparar(await _cuentas(tx, libro), previo);
    for (final (i, registro) in registros.indexed) {
      final valores = _valores(libro, registro);
      final etiqueta = registro.etiqueta.trim();
      if (etiqueta.isNotEmpty) {
        await tx.insert('catalogos', {
          'libro': libro,
          'tipo': 'etiqueta',
          'nombre': etiqueta,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
      if (registro.meta != null) {
        final meta = await tx.query(
          'metas',
          columns: ['cuenta'],
          where: 'libro=? AND id=?',
          whereArgs: [libro, registro.meta],
        );
        if (registro.tipo != TipoMovimiento.transferencia ||
            meta.isEmpty ||
            meta.single['cuenta'] != registro.destino) {
          throw const FormatException(
            'El aporte debe ir a la cuenta de la meta.',
          );
        }
      }
      if (i == 0 && editar != null) {
        if (registro.id != editar) {
          throw ArgumentError('El ID del movimiento debe conservarse.');
        }
        await tx.update(
          'movimientos',
          valores,
          where: 'libro=? AND id=?',
          whereArgs: [libro, editar],
        );
      } else {
        await tx.insert('movimientos', valores);
      }
    }
  });

  Future<Map<TipoCatalogo, List<String>>> catalogos(String libro) async {
    final filas = await _db.query(
      'catalogos',
      where: 'libro=?',
      whereArgs: [libro],
      orderBy: 'nombre',
    );
    return {
      for (final tipo in TipoCatalogo.values)
        tipo: [
          for (final fila in filas.where((f) => f['tipo'] == tipo.name))
            fila['nombre'] as String,
        ],
    };
  }

  Future<void> agregarCatalogo(
    String libro,
    TipoCatalogo tipo,
    String nombre,
  ) => _escribir((tx) async {
    await tx.insert('catalogos', {
      'libro': libro,
      'tipo': tipo.name,
      'nombre': _nombre(nombre),
    });
  });

  @override
  Future<void> borrarMovimiento(String libro, String id) =>
      _escribir((tx) async {
        final filas = await tx.delete(
          'movimientos',
          where: 'libro=? AND id=?',
          whereArgs: [libro, id],
        );
        if (filas != 1) throw const ConflictoDeDatos();
      });
}
