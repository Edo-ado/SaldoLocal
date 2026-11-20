import '../../libros/dominio/libros.dart';

enum TipoMovimiento { ingreso, gasto, transferencia }

class Movimiento {
  const Movimiento({
    required this.id,
    required this.tipo,
    required this.cuenta,
    required this.fecha,
    required this.importe,
    required this.tasa,
    required this.categoria,
    this.destino,
    this.recibido,
    this.tasaDestino,
    this.miembro = 'Yo',
    this.etiqueta = '',
    this.nota = '',
    this.comprobante = '',
    this.meta,
  });
  final String id,
      cuenta,
      fecha,
      categoria,
      miembro,
      etiqueta,
      nota,
      comprobante;
  final TipoMovimiento tipo;
  final int importe;
  final double tasa;
  final String? destino, meta;
  final int? recibido;
  final double? tasaDestino;
}

class ConflictoDeDatos implements Exception {
  const ConflictoDeDatos();
}

abstract interface class RepositorioMovimientos {
  /// Inserta el conjunto completo o revierte todas sus filas.
  Future<void> agregar(String libro, List<Movimiento> movimientos);
  Future<List<Movimiento>> movimientos(String libro);

  /// Lee las tasas y el registro anterior dentro de la misma transacción.
  /// El primer elemento reemplaza el movimiento editado, si corresponde.
  Future<void> guardarMovimiento(
    String libro,
    String? editar,
    List<Movimiento> Function(List<Cuenta>, Movimiento?) preparar,
  );
  Future<void> borrarMovimiento(String libro, String id);
}
