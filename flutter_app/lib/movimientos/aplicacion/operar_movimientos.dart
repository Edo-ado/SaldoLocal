import '../../dominio/fechas.dart';
import '../../dominio/identificador.dart';
import '../../dominio/importes.dart';
import '../../libros/dominio/libros.dart';
import '../dominio/movimiento.dart';
import 'guardar_transferencia.dart';

class OperarMovimientos {
  const OperarMovimientos(this.repositorio);
  final RepositorioMovimientos repositorio;

  Future<void> guardar(
    String libro, {
    String? editar,
    String? id,
    required TipoMovimiento tipo,
    required String cuenta,
    String? destino,
    required String fecha,
    required String expresion,
    String categoria = 'Otros',
    String comision = '',
    String categoriaComision = 'Comisión',
    String nota = '',
    String? miembro,
    String? etiqueta,
  }) => _guardar(
    libro,
    editar,
    id,
    fecha,
    expresion,
    comision,
    categoriaComision,
    categoria,
    nota,
    miembro,
    etiqueta,
    (_) => (tipo: tipo, cuenta: cuenta, destino: destino),
  );

  Future<void> liquidar(
    String libro, {
    required String prestamo,
    required String contrapartida,
    required String fecha,
    required String expresion,
    String comision = '',
    String nota = '',
  }) => _guardar(
    libro,
    null,
    null,
    fecha,
    expresion,
    comision,
    'Comisión',
    'Transferencia',
    nota,
    null,
    null,
    (cuentas) {
      final tipo = _cuenta(cuentas, prestamo).tipo;
      if (tipo != 'Por pagar' && tipo != 'Por cobrar') {
        throw const FormatException('Elegí una cuenta de préstamo.');
      }
      return (
        tipo: TipoMovimiento.transferencia,
        cuenta: tipo == 'Por pagar' ? contrapartida : prestamo,
        destino: tipo == 'Por pagar' ? prestamo : contrapartida,
      );
    },
  );

  Future<void> _guardar(
    String libro,
    String? editar,
    String? id,
    String fecha,
    String expresion,
    String comision,
    String categoriaComision,
    String categoria,
    String nota,
    String? miembro,
    String? etiqueta,
    ({TipoMovimiento tipo, String cuenta, String? destino}) Function(
      List<Cuenta>,
    )
    ruta,
  ) async {
    validarFecha(fecha);
    final importe = evaluarImporte(expresion);
    if (importe <= 0) {
      throw const FormatException('El importe debe ser positivo.');
    }
    final nuevoId = editar ?? id ?? nuevoIdentificador();
    await repositorio.guardarMovimiento(libro, editar, (cuentas, anterior) {
      final seleccion = ruta(cuentas);
      final tipo = seleccion.tipo;
      if (anterior != null && anterior.tipo != tipo) {
        throw const FormatException(
          'El tipo del movimiento se conserva al editar.',
        );
      }
      final origen = _cuenta(cuentas, seleccion.cuenta);
      final transferencia = tipo == TipoMovimiento.transferencia;
      final destino = transferencia
          ? _cuenta(cuentas, seleccion.destino)
          : null;
      if (destino?.id == origen.id) {
        throw const FormatException('Elegí una cuenta de destino distinta.');
      }
      final tasa = anterior?.cuenta == origen.id ? anterior!.tasa : origen.tasa;
      final tasaDestino = destino == null
          ? null
          : anterior?.destino == destino.id
          ? anterior!.tasaDestino
          : destino.tasa;
      final movimiento = Movimiento(
        id: nuevoId,
        tipo: tipo,
        cuenta: origen.id,
        fecha: fecha,
        importe: importe,
        tasa: tasa,
        destino: destino?.id,
        tasaDestino: tasaDestino,
        recibido: tasaDestino == null
            ? null
            : convertirImporte(importe, tasa, tasaDestino),
        categoria: transferencia ? 'Transferencia' : categoria,
        nota: nota,
        miembro: miembro ?? anterior?.miembro ?? 'Yo',
        etiqueta: etiqueta ?? anterior?.etiqueta ?? '',
        comprobante: anterior?.comprobante ?? '',
        meta: anterior?.meta,
      );
      if (!transferencia) return [movimiento];
      final cargo = comision.trim().isEmpty ? 0 : evaluarImporte(comision);
      if (cargo < 0) {
        throw const FormatException('La comisión debe ser positiva.');
      }
      return registrosTransferencia(
        movimiento,
        comision: cargo,
        categoriaComision: categoriaComision,
      );
    });
  }

  Cuenta _cuenta(List<Cuenta> cuentas, String? id) {
    for (final c in cuentas) {
      if (c.id == id) return c;
    }
    throw const FormatException('Elegí una cuenta del libro activo.');
  }
}
