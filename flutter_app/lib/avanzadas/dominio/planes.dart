import '../../dominio/fechas.dart';
import '../../movimientos/dominio/movimiento.dart';
import 'calendario.dart';
import 'reportes.dart';

enum PeriodoPresupuesto { fijo, semanal, mensual }

enum PlanMeta { libre, semanal, semanas52 }

typedef Presupuesto = ({
  String id,
  String nombre,
  int limite,
  String inicio,
  String fin,
  String? categoria,
  bool excluir,
  PeriodoPresupuesto periodo,
  bool acumular,
});
typedef Meta = ({
  String id,
  String nombre,
  String cuenta,
  int objetivo,
  String fin,
  PlanMeta plan,
});

typedef Ventana = ({String inicio, String fin, int anteriores});
Ventana ventanaPresupuesto(Presupuesto plan, String hoy) {
  validarFecha(hoy);
  validarFecha(plan.inicio);
  validarFecha(plan.fin);
  if (plan.periodo == PeriodoPresupuesto.fijo) {
    return (inicio: plan.inicio, fin: plan.fin, anteriores: 0);
  }
  final ciclo = plan.periodo == PeriodoPresupuesto.semanal
      ? Ciclo.semanal
      : Ciclo.mensual;
  final ancla = int.parse(plan.inicio.substring(8));
  var inicio = plan.inicio;
  var siguiente = avanzarFecha(inicio, ciclo, ancla);
  var anteriores = 0;
  while (siguiente.compareTo(hoy) <= 0) {
    inicio = siguiente;
    anteriores++;
    siguiente = avanzarFecha(inicio, ciclo, ancla);
  }
  return (inicio: inicio, fin: diaAnterior(siguiente), anteriores: anteriores);
}

({Ventana ventana, int gastado, int disponible, int asignado})
estadoPresupuesto(Presupuesto plan, List<Movimiento> movimientos, String hoy) {
  final ventana = ventanaPresupuesto(plan, hoy);
  final elegidos = movimientos.where(
    (m) =>
        plan.categoria == null ||
        (plan.excluir
            ? m.categoria != plan.categoria
            : m.categoria == plan.categoria),
  );
  final anteriores = plan.acumular && ventana.anteriores > 0
      ? totalBase(
          elegidos.where(
            (m) =>
                m.fecha.compareTo(plan.inicio) >= 0 &&
                m.fecha.compareTo(ventana.inicio) < 0,
          ),
          TipoMovimiento.gasto,
        )
      : 0;
  final asignado =
      plan.limite +
      (plan.acumular ? ventana.anteriores * plan.limite - anteriores : 0);
  final gastado = totalBase(
    elegidos.where(
      (m) =>
          m.fecha.compareTo(ventana.inicio) >= 0 &&
          m.fecha.compareTo(ventana.fin) <= 0,
    ),
    TipoMovimiento.gasto,
  );
  return (
    ventana: ventana,
    gastado: gastado,
    disponible: asignado - gastado,
    asignado: asignado,
  );
}

int aportado(Meta meta, Iterable<Movimiento> movimientos) => movimientos
    .where(
      (m) =>
          m.meta == meta.id &&
          m.tipo == TipoMovimiento.transferencia &&
          m.destino == meta.cuenta,
    )
    .fold(0, (suma, m) => suma + m.recibido!);

int? pautaMeta(Meta meta, DateTime ahora) {
  if (meta.plan == PlanMeta.libre) return null;
  final restante = DateTime.parse('${meta.fin}T00:00:00Z').difference(ahora);
  final semanas = (restante.inMilliseconds / Duration.millisecondsPerDay / 7)
      .ceil()
      .clamp(1, 530000);
  return (meta.objetivo / (meta.plan == PlanMeta.semanas52 ? 1378 : semanas))
      .round();
}
