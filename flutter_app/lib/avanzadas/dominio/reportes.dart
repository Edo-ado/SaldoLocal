import '../../dominio/fechas.dart';
import '../../dominio/importes.dart';
import '../../libros/dominio/libros.dart';
import '../../libros/dominio/saldos.dart';
import '../../movimientos/dominio/movimiento.dart';

enum Agrupar { categoria, cuenta, miembro, etiqueta }

typedef FiltroReporte = ({
  String? mes,
  String? desde,
  String? hasta,
  String? cuenta,
});
typedef PuntoPatrimonio = ({String fecha, int neto});
typedef Reporte = ({
  int ingresos,
  int gastos,
  Map<String, int> ingresosPorGrupo,
  Map<String, int> gastosPorGrupo,
  List<PuntoPatrimonio> patrimonio,
});

double importeBase(Movimiento m) => (m.importe / 100) * m.tasa;

int totalBase(Iterable<Movimiento> movimientos, TipoMovimiento tipo) =>
    redondearCentesimos(
      movimientos
          .where((m) => m.tipo == tipo)
          .fold(0.0, (suma, m) => suma + importeBase(m)),
    );

Reporte calcularReporte(
  List<Cuenta> cuentas,
  List<Movimiento> movimientos,
  FiltroReporte filtro,
  Agrupar agrupacion,
  String hoy,
) {
  final (:mes, :desde, :hasta, cuenta: cuentaFiltro) = filtro;
  if (desde != null) validarFecha(desde);
  if (hasta != null) validarFecha(hasta);
  if (mes != null) validarFecha('$mes-01');
  if (desde != null && hasta != null && desde.compareTo(hasta) > 0) {
    throw const FormatException('Desde debe ser anterior o igual a Hasta.');
  }
  final filas = movimientos
      .where(
        (m) =>
            (desde != null ||
                hasta != null ||
                mes == null ||
                m.fecha.startsWith(mes)) &&
            (desde == null || m.fecha.compareTo(desde) >= 0) &&
            (hasta == null || m.fecha.compareTo(hasta) <= 0) &&
            (cuentaFiltro == null ||
                m.cuenta == cuentaFiltro ||
                m.destino == cuentaFiltro),
      )
      .toList();
  final nombres = {for (final c in cuentas) c.id: c.nombre};
  Map<String, int> agrupar(TipoMovimiento tipo) {
    final totales = <String, double>{};
    for (final m in filas.where((m) => m.tipo == tipo)) {
      final grupo = switch (agrupacion) {
        Agrupar.categoria => m.categoria,
        Agrupar.cuenta => nombres[m.cuenta]!,
        Agrupar.miembro => m.miembro,
        Agrupar.etiqueta => m.etiqueta.isEmpty ? 'Sin etiqueta' : m.etiqueta,
      };
      totales.update(
        grupo,
        (suma) => suma + importeBase(m),
        ifAbsent: () => importeBase(m),
      );
    }
    final orden = totales.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return {
      for (final fila in orden) fila.key: redondearCentesimos(fila.value),
    };
  }

  final fechas = filas.map((m) => m.fecha).toSet();
  final primera =
      desde ??
      (mes == null ? (fechas.toList()..sort()).firstOrNull ?? hoy : '$mes-01');
  final ordenadas = (fechas..add(primera)).toList()..sort();
  return (
    ingresos: totalBase(filas, TipoMovimiento.ingreso),
    gastos: totalBase(filas, TipoMovimiento.gasto),
    ingresosPorGrupo: agrupar(TipoMovimiento.ingreso),
    gastosPorGrupo: agrupar(TipoMovimiento.gasto),
    patrimonio: [
      for (final fecha in ordenadas)
        (
          fecha: fecha,
          neto: Saldos(cuentas, movimientos, fecha).patrimonio(cuentas).neto,
        ),
    ],
  );
}
