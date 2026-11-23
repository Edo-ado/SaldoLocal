import '../../avanzadas/dominio/reportes.dart';
import '../../dominio/fechas.dart';
import '../../dominio/identificador.dart';
import '../../dominio/importes.dart';
import '../../libros/dominio/libros.dart';
import '../../movimientos/aplicacion/operar_movimientos.dart';
import '../../movimientos/dominio/movimiento.dart';
import 'copia_v1.dart';

const camposCsv = [
  'date',
  'type',
  'account',
  'to',
  'value',
  'category',
  'member',
  'tag',
  'note',
];

List<List<String>> analizarCsv(String texto) {
  final filas = <List<String>>[];
  var fila = <String>[];
  var campo = StringBuffer();
  var entreComillas = false;
  var cerrada = false;

  void terminarCampo() {
    fila.add(campo.toString());
    campo = StringBuffer();
    cerrada = false;
  }

  for (var i = texto.startsWith('\uFEFF') ? 1 : 0; i < texto.length; i++) {
    final c = texto[i];
    if (entreComillas) {
      if (c == '"') {
        if (i + 1 < texto.length && texto[i + 1] == '"') {
          campo.write(c);
          i++;
        } else {
          entreComillas = false;
          cerrada = true;
        }
      } else {
        campo.write(c);
      }
    } else if (c == ',' || c == '\r' || c == '\n') {
      terminarCampo();
      if (c != ',') {
        filas.add(fila);
        fila = <String>[];
        if (c == '\r' && i + 1 < texto.length && texto[i + 1] == '\n') i++;
      }
    } else if (!cerrada && campo.isEmpty && c == '"') {
      entreComillas = true;
    } else if (cerrada || c == '"') {
      throw const FormatException('Comillas inválidas en el CSV.');
    } else {
      campo.write(c);
    }
  }
  if (entreComillas) throw const FormatException('CSV incompleto.');
  if (cerrada || campo.isNotEmpty || fila.isNotEmpty) {
    terminarCampo();
    filas.add(fila);
  }
  return filas;
}

List<List<String>> leerMovimientosCsv(String texto) {
  final filas = analizarCsv(texto);
  if (filas.isEmpty ||
      filas.first.length != camposCsv.length ||
      filas.first.indexed.any((par) => par.$2 != camposCsv[par.$1])) {
    throw const FormatException('Encabezado CSV inválido.');
  }
  final datos = filas
      .skip(1)
      .where((fila) => fila.length != 1 || fila.single.isNotEmpty)
      .toList();
  if (datos.any((fila) => fila.length != camposCsv.length)) {
    throw const FormatException('Cada fila debe tener nueve columnas.');
  }
  return datos;
}

List<Movimiento> prepararCsv(List<List<String>> filas, List<Cuenta> cuentas) {
  final porNombre = {for (final c in cuentas) c.nombre: c.id};
  final movimientos = <Movimiento>[];
  for (final (i, fila) in filas.indexed) {
    try {
      final tipo = tiposV1[fila[1]];
      final cuenta = porNombre[fila[2]];
      final destino = porNombre[fila[3]];
      if (tipo == null ||
          cuenta == null ||
          (tipo == 'transferencia' && destino == null)) {
        throw const FormatException(
          'Revisá el tipo y los nombres de las cuentas del libro.',
        );
      }
      movimientos.addAll(
        prepararMovimiento(
          cuentas,
          (
            tipo: TipoMovimiento.values.byName(tipo),
            cuenta: cuenta,
            destino: destino,
          ),
          id: nuevoIdentificador(),
          fecha: fila[0],
          importe: evaluarImporte(fila[4]),
          categoria: fila[5],
          miembro: fila[6].isEmpty ? 'Yo' : fila[6],
          etiqueta: fila[7],
          nota: fila[8],
        ),
      );
    } on FormatException catch (error) {
      throw FormatException('Fila ${i + 2}. ${error.message}');
    }
  }
  return movimientos;
}

String exportarCsv(List<Cuenta> cuentas, List<Movimiento> movimientos) {
  final nombres = {for (final c in cuentas) c.id: c.nombre};
  return [
        camposCsv,
        for (final m in movimientos)
          [
            m.fecha,
            tiposV1.entries.singleWhere((e) => e.value == m.tipo.name).key,
            nombres[m.cuenta]!,
            nombres[m.destino] ?? '',
            formatearImporte(m.importe),
            m.categoria,
            m.miembro,
            m.etiqueta,
            m.nota,
          ],
      ]
      .map(
        (fila) =>
            fila.map((valor) => '"${valor.replaceAll('"', '""')}"').join(','),
      )
      .join('\r\n');
}

List<Movimiento> filtrarExportacionCsv(
  Iterable<Movimiento> movimientos, {
  String mes = '',
  String minimo = '',
  String maximo = '',
  String miembro = '',
  String categoria = '',
}) {
  final periodo = mes.trim();
  if (periodo.isNotEmpty) validarFecha('$periodo-01');
  final inferior = minimo.trim().isEmpty ? null : evaluarImporte(minimo) / 100;
  final superior = maximo.trim().isEmpty ? null : evaluarImporte(maximo) / 100;
  if (inferior != null && superior != null && inferior > superior) {
    throw const FormatException(
      'El importe mínimo debe ser menor o igual al máximo.',
    );
  }
  return movimientos
      .where(
        (m) =>
            (periodo.isEmpty || m.fecha.startsWith('$periodo-')) &&
            (miembro.isEmpty || m.miembro == miembro) &&
            (categoria.isEmpty || m.categoria == categoria) &&
            (inferior == null || importeBase(m) >= inferior) &&
            (superior == null || importeBase(m) <= superior),
      )
      .toList();
}
