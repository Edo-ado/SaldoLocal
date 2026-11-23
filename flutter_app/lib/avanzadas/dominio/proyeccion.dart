import '../../dominio/fechas.dart';
import '../../libros/dominio/libros.dart';
import '../../libros/dominio/saldos.dart';
import '../../movimientos/dominio/movimiento.dart';
import 'reportes.dart';

({int patrimonio, int flujo, Map<int, int> estimaciones}) proyectar(
  List<Cuenta> cuentas,
  List<Movimiento> movimientos,
  String hoy,
) {
  final fin = DateTime.parse('${validarFecha(hoy)}T00:00:00Z');
  final desde = fechaLocal(fin.subtract(const Duration(days: 29)));
  final recientes = movimientos.where(
    (m) => m.fecha.compareTo(desde) >= 0 && m.fecha.compareTo(hoy) <= 0,
  );
  final flujo =
      totalBase(recientes, TipoMovimiento.ingreso) -
      totalBase(recientes, TipoMovimiento.gasto);
  final patrimonio = Saldos(cuentas, movimientos, hoy).patrimonio(cuentas).neto;
  return (
    patrimonio: patrimonio,
    flujo: flujo,
    estimaciones: {
      for (final dias in [30, 60, 90]) dias: patrimonio + flujo * (dias ~/ 30),
    },
  );
}
