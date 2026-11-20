import '../../movimientos/dominio/movimiento.dart';
import 'calendario.dart';

typedef Recurrencia = ({
  String id,
  String cuenta,
  String? destino,
  String siguiente,
  int ancla,
  Ciclo ciclo,
  TipoMovimiento tipo,
  int importe,
  int comision,
  String categoria,
  String nota,
  String miembro,
  String etiqueta,
  String categoriaComision,
});

typedef Recordatorio = ({String id, String mensaje, DateTime fecha, int dias});

DateTime? proximoRecordatorio(Recordatorio r, DateTime ahora) {
  if (r.fecha.isAfter(ahora)) return r.fecha;
  if (r.dias == 0) return null;
  final paso = Duration(days: r.dias).inMilliseconds;
  final saltos =
      (ahora.millisecondsSinceEpoch - r.fecha.millisecondsSinceEpoch) ~/ paso +
      1;
  return r.fecha.add(Duration(milliseconds: saltos * paso));
}
