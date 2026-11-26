import 'package:flutter_test/flutter_test.dart';
import 'package:saldolocal_flutter/movimientos/dominio/periodo.dart';

void main() {
  test('Calcula semana, quincena y mes alrededor de un día', () {
    final dia = DateTime(2026, 11, 25); // miércoles
    expect(periodoDe(dia, ModoPeriodo.semana), (
      desde: '2026-11-23',
      hasta: '2026-11-29',
    ));
    expect(periodoDe(dia, ModoPeriodo.quincena), (
      desde: '2026-11-16',
      hasta: '2026-11-30',
    ));
    expect(periodoDe(DateTime(2026, 11, 10), ModoPeriodo.quincena), (
      desde: '2026-11-01',
      hasta: '2026-11-15',
    ));
    expect(periodoDe(dia, ModoPeriodo.mes), (
      desde: '2026-11-01',
      hasta: '2026-11-30',
    ));
    // La semana puede cruzar de mes y de año.
    expect(periodoDe(DateTime(2026, 12, 31), ModoPeriodo.semana), (
      desde: '2026-12-28',
      hasta: '2027-01-03',
    ));
  });
}
