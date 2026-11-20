import '../../dominio/fechas.dart';
import '../../dominio/importes.dart';
import '../../movimientos/dominio/movimiento.dart';
import 'libros.dart';

typedef Patrimonio = ({int activos, int deuda, int neto});

class Saldos {
  Saldos(
    Iterable<Cuenta> cuentas,
    Iterable<Movimiento> movimientos,
    String hasta,
  ) {
    validarFecha(hasta);
    for (final c in cuentas) {
      _saldos[c.id] = c.apertura.compareTo(hasta) <= 0 ? c.saldoInicial : 0;
    }
    for (final m in movimientos) {
      if (m.fecha.compareTo(hasta) > 0) continue;
      _saldos.update(
        m.cuenta,
        (saldo) =>
            saldo + (m.tipo == TipoMovimiento.ingreso ? m.importe : -m.importe),
      );
      final destino = m.destino;
      if (destino != null) {
        _saldos.update(destino, (saldo) => saldo + m.recibido!);
      }
    }
  }

  final _saldos = <String, int>{};

  int de(String cuenta) => _saldos[cuenta]!;

  Patrimonio patrimonio(Iterable<Cuenta> cuentas) {
    var activos = 0.0;
    var deuda = 0.0;
    for (final c in cuentas.where((cuenta) => cuenta.incluir)) {
      final base = (de(c.id) / 100) * c.tasa;
      if (base < 0) {
        deuda -= base;
      } else {
        activos += base;
      }
    }
    return (
      activos: redondearCentesimos(activos),
      deuda: redondearCentesimos(deuda),
      neto: redondearCentesimos(activos - deuda),
    );
  }
}
