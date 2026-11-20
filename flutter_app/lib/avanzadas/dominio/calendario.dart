import '../../dominio/fechas.dart';

enum Ciclo { diario, semanal, mensual }

String avanzarFecha(String fecha, Ciclo ciclo, int ancla) {
  final dia = DateTime.parse('${validarFecha(fecha)}T00:00:00Z');
  if (ciclo != Ciclo.mensual) {
    return validarFecha(
      fechaLocal(dia.add(Duration(days: ciclo == Ciclo.diario ? 1 : 7))),
    );
  }
  if (ancla < 1 || ancla > 31) {
    throw const FormatException(
      'El día de referencia debe estar entre 1 y 31.',
    );
  }
  final fin = DateTime.utc(dia.year, dia.month + 2, 0).day;
  return validarFecha(
    fechaLocal(
      DateTime.utc(dia.year, dia.month + 1, ancla <= fin ? ancla : fin),
    ),
  );
}

String diaAnterior(String fecha) => fechaLocal(
  DateTime.parse('${fecha}T00:00:00Z').subtract(const Duration(days: 1)),
);
