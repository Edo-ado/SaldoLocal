import '../../dominio/identificador.dart';
import '../dominio/movimiento.dart';

class GuardarTransferencia {
  const GuardarTransferencia(this.repositorio);
  final RepositorioMovimientos repositorio;

  Future<void> ejecutar(
    String libro,
    Movimiento transferencia, {
    int comision = 0,
    String? idComision,
    String categoriaComision = 'Comisión',
  }) async {
    if (transferencia.tipo != TipoMovimiento.transferencia ||
        transferencia.destino == null ||
        transferencia.destino == transferencia.cuenta ||
        comision < 0 ||
        (comision > 0 && idComision?.isEmpty == true)) {
      throw ArgumentError('Transferencia o comisión inválida.');
    }
    await repositorio.agregar(libro, [
      transferencia,
      if (comision > 0)
        Movimiento(
          id: idComision ?? nuevoIdentificador(),
          tipo: TipoMovimiento.gasto,
          cuenta: transferencia.cuenta,
          fecha: transferencia.fecha,
          importe: comision,
          tasa: transferencia.tasa,
          categoria: categoriaComision,
          miembro: transferencia.miembro,
          etiqueta: transferencia.etiqueta,
          nota: transferencia.nota,
        ),
    ]);
  }
}
