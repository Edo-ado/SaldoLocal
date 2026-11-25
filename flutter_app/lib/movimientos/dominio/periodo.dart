import '../../dominio/fechas.dart';

enum ModoPeriodo { semana, quincena, mes }

/// Rango de fechas ISO (AAAA-MM-DD), ambos extremos incluidos.
typedef Periodo = ({String desde, String hasta});

const _meses = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];

String nombreMes(int mes) => _meses[mes - 1];

/// Período que contiene al [dia]: semana de lunes a domingo, quincena
/// (1–15 o 16–fin de mes) o mes completo.
Periodo periodoDe(DateTime dia, ModoPeriodo modo) {
  final ultimo = DateTime(dia.year, dia.month + 1, 0).day;
  final (inicio, fin) = switch (modo) {
    ModoPeriodo.semana => (
      DateTime(dia.year, dia.month, dia.day - (dia.weekday - 1)),
      DateTime(dia.year, dia.month, dia.day - (dia.weekday - 1) + 6),
    ),
    ModoPeriodo.quincena =>
      dia.day <= 15
          ? (
              DateTime(dia.year, dia.month, 1),
              DateTime(dia.year, dia.month, 15),
            )
          : (
              DateTime(dia.year, dia.month, 16),
              DateTime(dia.year, dia.month, ultimo),
            ),
    ModoPeriodo.mes => (
      DateTime(dia.year, dia.month, 1),
      DateTime(dia.year, dia.month, ultimo),
    ),
  };
  return (desde: fechaLocal(inicio), hasta: fechaLocal(fin));
}

String etiquetaPeriodo(Periodo p, ModoPeriodo modo) {
  final a = DateTime.parse(p.desde);
  final b = DateTime.parse(p.hasta);
  if (modo == ModoPeriodo.mes) {
    final nombre = nombreMes(a.month);
    return '${nombre[0].toUpperCase()}${nombre.substring(1)} ${a.year}';
  }
  String corto(DateTime d) => '${d.day} ${nombreMes(d.month).substring(0, 3)}';
  return '${corto(a)} – ${corto(b)}';
}

const _diasSemana = [
  'lunes',
  'martes',
  'miércoles',
  'jueves',
  'viernes',
  'sábado',
  'domingo',
];

/// Ejemplo: "miércoles 25 de noviembre".
String etiquetaDia(String fecha) {
  final d = DateTime.parse(fecha);
  return '${_diasSemana[d.weekday - 1]} ${d.day} de ${nombreMes(d.month)}';
}

/// Ejemplo: "mié 25 nov".
String etiquetaDiaCorta(String fecha) {
  final d = DateTime.parse(fecha);
  return '${_diasSemana[d.weekday - 1].substring(0, 3)} ${d.day} '
      '${nombreMes(d.month).substring(0, 3)}';
}
