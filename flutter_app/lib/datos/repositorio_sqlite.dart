import 'package:sqflite/sqflite.dart';

import '../libros/dominio/libros.dart';
import '../movimientos/dominio/movimiento.dart';

class RepositorioSqlite implements RepositorioLibros, RepositorioMovimientos {
  const RepositorioSqlite(this._db);
  final Database _db;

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

  @override
  Future<void> crearLibro(Libro libro) => _escribir((tx) async {
    await tx.insert('libros', {
      'id': libro.id,
      'nombre': libro.nombre,
      'moneda': libro.moneda,
    });
  });

  @override
  Future<List<Libro>> libros() async => [
    for (final row in await _db.query('libros', orderBy: 'nombre,id'))
      (
        id: row['id'] as String,
        nombre: row['nombre'] as String,
        moneda: row['moneda'] as String,
      ),
  ];

  @override
  Future<void> crearCuenta(String libro, Cuenta cuenta) =>
      _escribir((tx) async {
        if (!cuenta.tasa.isFinite || cuenta.tasa <= 0) {
          throw ArgumentError('Tasa inválida.');
        }
        await tx.insert('cuentas', {
          'libro': libro,
          'id': cuenta.id,
          'nombre': cuenta.nombre,
          'moneda': cuenta.moneda,
          'inicial': cuenta.saldoInicial,
          'tasa': cuenta.tasa,
          'tipo': cuenta.tipo,
          'apertura': cuenta.apertura,
          'incluir': cuenta.incluir ? 1 : 0,
        });
      });

  @override
  Future<List<Cuenta>> cuentas(String libro) async => [
    for (final r in await _db.query(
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
  Future<void> agregar(String libro, List<Movimiento> movimientos) =>
      _escribir((tx) async {
        for (final m in movimientos) {
          if (!m.tasa.isFinite || m.tasaDestino?.isFinite == false) {
            throw ArgumentError('Tasa inválida.');
          }
          await tx.insert('movimientos', {
            'libro': libro,
            'id': m.id,
            'tipo': m.tipo.name,
            'cuenta': m.cuenta,
            'destino': m.destino,
            'importe': m.importe,
            'recibido': m.recibido,
            'tasa': m.tasa,
            'tasa_destino': m.tasaDestino,
            'categoria': m.categoria,
            'fecha': m.fecha,
            'miembro': m.miembro,
            'etiqueta': m.etiqueta,
            'nota': m.nota,
            'comprobante': m.comprobante,
            'meta': m.meta,
          });
        }
      });

  @override
  Future<List<Movimiento>> movimientos(String libro) async => [
    for (final r in await _db.query(
      'movimientos',
      where: 'libro=?',
      whereArgs: [libro],
      orderBy: 'fecha,rowid',
    ))
      Movimiento(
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
      ),
  ];
}
