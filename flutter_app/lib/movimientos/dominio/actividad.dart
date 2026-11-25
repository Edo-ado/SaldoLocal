import '../../libros/dominio/libros.dart';
import 'movimiento.dart';

const nombresMovimiento = {
  TipoMovimiento.ingreso: 'Ingreso',
  TipoMovimiento.gasto: 'Gasto',
  TipoMovimiento.transferencia: 'Transferencia',
};

List<Movimiento> buscarActividad(
  Iterable<Movimiento> movimientos,
  Iterable<Cuenta> cuentas, {
  String mes = '',
  String desde = '',
  String hasta = '',
  String busqueda = '',
}) {
  final nombres = {for (final cuenta in cuentas) cuenta.id: cuenta.nombre};
  final consulta = busqueda.trim().toLowerCase();
  final periodo = mes.trim();
  return movimientos
      .where(
        (m) =>
            (periodo.isEmpty || m.fecha.startsWith('$periodo-')) &&
            (desde.isEmpty || m.fecha.compareTo(desde) >= 0) &&
            (hasta.isEmpty || m.fecha.compareTo(hasta) <= 0) &&
            (consulta.isEmpty ||
                [
                  nombresMovimiento[m.tipo],
                  m.categoria,
                  m.etiqueta,
                  m.nota,
                  m.miembro,
                  nombres[m.cuenta],
                  nombres[m.destino],
                ].nonNulls.join(' ').toLowerCase().contains(consulta)),
      )
      .toList();
}
