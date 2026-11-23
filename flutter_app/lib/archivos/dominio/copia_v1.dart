import 'dart:convert';

import '../../dominio/fechas.dart';
import '../../dominio/importes.dart';

typedef FilaCopia = Map<String, Object?>;

const tiposV1 = {
  'Ingreso': 'ingreso',
  'Gasto': 'gasto',
  'Transferencia': 'transferencia',
};
const planesV1 = {
  'Libre': 'libre',
  'Semanal': 'semanal',
  '52 semanas': 'semanas52',
};
const periodosV1 = {
  'Fechas fijas': 'fijo',
  'Semanal': 'semanal',
  'Mensual': 'mensual',
};
const ordenCopia = [
  'libros',
  'cuentas',
  'catalogos',
  'metas',
  'presupuestos',
  'movimientos',
  'recurrencias',
  'recordatorios',
  'seleccion',
];

class CopiaV1 {
  CopiaV1._();
  final filas = {for (final tabla in ordenCopia) tabla: <FilaCopia>[]};

  int get libros => filas['libros']!.length;
  int get movimientos => filas['movimientos']!.length;

  static CopiaV1 leer(
    String json, {
    required String hoy,
    bool origenWebView = false,
  }) {
    final raiz = _mapa(
      jsonDecode(json.startsWith('\uFEFF') ? json.substring(1) : json),
    );
    if (raiz['version'] != 1 &&
        !(origenWebView && !raiz.containsKey('version'))) {
      throw const FormatException('Versión de copia incompatible.');
    }
    final copia = CopiaV1._();
    final activo = _texto(raiz, 'active');
    for (final libro in _objetos(raiz, 'books')) {
      copia._libro(libro, hoy);
    }
    if (!copia.filas['libros']!.any((fila) => fila['id'] == activo)) {
      throw const FormatException('El libro activo no existe en la copia.');
    }
    copia.filas['seleccion']!.add({'unica': 1, 'libro': activo});
    return copia;
  }

  void _agregar(
    String tabla,
    String libro,
    Map<String, dynamic> objeto,
    FilaCopia valores,
  ) {
    filas[tabla]!.add({
      'libro': libro,
      'id': _identificador(objeto),
      ...valores,
    });
  }

  void _libro(Map<String, dynamic> libro, String hoy) {
    final id = _identificador(libro);
    filas['libros']!.add({
      'id': id,
      'nombre': _texto(libro, 'name'),
      'moneda': _texto(libro, 'base'),
    });
    final movimientos = _objetos(libro, 'entries');
    final apertura = <String, String>{};
    for (final m in movimientos) {
      final fecha = validarFecha(_texto(m, 'date'));
      for (final cuenta in [_texto(m, 'account'), _texto(m, 'to', '')]) {
        if (cuenta.isNotEmpty &&
            (apertura[cuenta]?.compareTo(fecha) ?? 1) > 0) {
          apertura[cuenta] = fecha;
        }
      }
      final tipo = _opcion(tiposV1, m, 'type');
      final esTransferencia = tipo == 'transferencia';
      final recibido = esTransferencia ? _importe(m, 'received') : null;
      if (recibido != null && recibido < 0) {
        throw const FormatException(
          'El importe recibido debe ser positivo o cero.',
        );
      }
      _agregar('movimientos', id, m, {
        'tipo': tipo,
        'cuenta': _texto(m, 'account'),
        'fecha': fecha,
        'importe': _positivo(_importe(m, 'value')),
        'tasa': _tasa(m, 'rate'),
        'destino': esTransferencia ? _texto(m, 'to') : null,
        'recibido': recibido,
        'tasa_destino': esTransferencia ? _tasa(m, 'destRate') : null,
        'categoria': _texto(m, 'category', 'Otros'),
        'miembro': _texto(m, 'member', 'Yo'),
        'etiqueta': _texto(m, 'tag', ''),
        'nota': _texto(m, 'note', ''),
        'comprobante': validarComprobante(_texto(m, 'photo', '')),
        'meta': _opcional(m, 'goal'),
      });
    }
    for (final a in _objetos(libro, 'accounts')) {
      _agregar('cuentas', id, a, {
        'nombre': _texto(a, 'name'),
        'moneda': _texto(a, 'currency'),
        'inicial': _importe(a, 'initial'),
        'tasa': _tasa(a, 'rate'),
        'tipo': _texto(a, 'kind', 'Otro'),
        'apertura': validarFecha(
          _texto(a, 'opened', apertura[_identificador(a)] ?? hoy),
        ),
        'incluir': a['included'] == false ? 0 : 1,
      });
    }
    for (final (clave, tipo) in [
      ('categories', 'categoria'),
      ('members', 'miembro'),
      ('tags', 'etiqueta'),
    ]) {
      for (final nombre in _lista(libro, clave).toSet()) {
        if (nombre is! String) {
          throw const FormatException('Catálogo inválido.');
        }
        filas['catalogos']!.add({'libro': id, 'tipo': tipo, 'nombre': nombre});
      }
    }
    for (final m in _objetos(libro, 'goals')) {
      _agregar('metas', id, m, {
        'nombre': _texto(m, 'name'),
        'cuenta': _texto(m, 'account'),
        'objetivo': _positivo(_importe(m, 'limit')),
        'fin': validarFecha(_texto(m, 'end')),
        'plan': _opcion(planesV1, m, 'plan', 'Libre'),
      });
    }
    for (final p in _objetos(libro, 'budgets')) {
      final inicio = validarFecha(_texto(p, 'start'));
      final fin = validarFecha(_texto(p, 'end'));
      if (fin.compareTo(inicio) < 0) {
        throw const FormatException('Período de presupuesto inválido.');
      }
      _agregar('presupuestos', id, p, {
        'nombre': _texto(p, 'name'),
        'limite': _positivo(_importe(p, 'limit')),
        'inicio': inicio,
        'fin': fin,
        'categoria': _opcional(p, 'category'),
        'filtro': _texto(p, 'match', 'Incluir') == 'Excluir'
            ? 'Excluir'
            : 'Incluir',
        'repeticion': _opcion(periodosV1, p, 'repeat', 'Fechas fijas'),
        'acumular': p['carry'] == 'Sí' ? 1 : 0,
      });
    }
    for (final r in _objetos(libro, 'schedules')) {
      final plantilla = _mapa(r['data']);
      final tipo = _opcion(tiposV1, plantilla, 'type');
      final ancla = r['anchor'];
      if (ancla is! int || ancla < 1 || ancla > 31) {
        throw const FormatException(
          'El día de la recurrencia debe estar entre 1 y 31.',
        );
      }
      final ciclo = _texto(r, 'cycle');
      if (!['Diaria', 'Semanal', 'Mensual'].contains(ciclo)) {
        throw const FormatException('Ciclo de recurrencia incompatible.');
      }
      final cuenta = _texto(plantilla, 'account');
      final destino = tipo == 'transferencia' ? _texto(plantilla, 'to') : null;
      final cargo = tipo == 'transferencia'
          ? _expresion(plantilla['fee'] ?? '')
          : 0;
      if (cargo < 0 || cuenta == destino) {
        throw const FormatException('Transferencia recurrente inválida.');
      }
      _agregar('recurrencias', id, r, {
        'cuenta': cuenta,
        'destino': destino,
        'siguiente': validarFecha(_texto(r, 'next')),
        'ancla': ancla,
        'ciclo': ciclo,
        'plantilla': jsonEncode({
          'tipo': tipo,
          'importe': _positivo(_expresion(plantilla['value'])),
          'comision': cargo,
          'categoria': _texto(plantilla, 'category', 'Otros'),
          'categoriaComision': _texto(plantilla, 'feeCategory', 'Comisión'),
          'nota': _texto(plantilla, 'note', ''),
          'miembro': _texto(plantilla, 'member', 'Yo'),
          'etiqueta': _texto(plantilla, 'tag', ''),
        }),
      });
    }
    if (libro['reminders'] != null) {
      for (final r in _objetos(libro, 'reminders')) {
        final fecha = DateTime.tryParse(_texto(r, 'when'));
        final dias = r['days'];
        if (fecha == null || ![0, 1, 7].contains(dias)) {
          throw const FormatException('Recordatorio inválido.');
        }
        _agregar('recordatorios', id, r, {
          'mensaje': _texto(r, 'note'),
          'fecha_hora': fecha.millisecondsSinceEpoch.toString(),
          'dias': dias,
        });
      }
    }
  }
}

Map<String, dynamic> _mapa(Object? valor) {
  if (valor is! Map<String, dynamic>) {
    throw const FormatException('Copia incompleta o incompatible.');
  }
  return valor;
}

List<dynamic> _lista(Map<String, dynamic> mapa, String clave) {
  final valor = mapa[clave];
  if (valor is! List) throw FormatException('Falta la lista $clave.');
  return valor;
}

List<Map<String, dynamic>> _objetos(Map<String, dynamic> mapa, String clave) =>
    _lista(mapa, clave).map(_mapa).toList();

String _texto(Map<String, dynamic> mapa, String clave, [String? defecto]) {
  final valor = mapa[clave] ?? defecto;
  if (valor is! String) {
    throw FormatException('Campo inválido en copia ($clave).');
  }
  return valor;
}

String _identificador(Map<String, dynamic> mapa) {
  final id = _texto(mapa, 'id');
  if (id.isEmpty) throw const FormatException('Identificador vacío.');
  return id;
}

String? _opcional(Map<String, dynamic> mapa, String clave) {
  final valor = _texto(mapa, clave, '');
  return valor.isEmpty ? null : valor;
}

String _opcion(
  Map<String, String> opciones,
  Map<String, dynamic> mapa,
  String clave, [
  String? defecto,
]) =>
    opciones[_texto(mapa, clave, defecto)] ??
    (throw FormatException('Opción inválida ($clave).'));

int _importe(Map<String, dynamic> mapa, String clave) {
  final valor = mapa[clave];
  if (valor is! num) throw FormatException('Importe inválido ($clave).');
  return redondearCentesimos(valor.toDouble());
}

int _positivo(int importe) {
  if (importe <= 0) {
    throw const FormatException('El importe debe ser positivo.');
  }
  return importe;
}

int _expresion(Object? texto) {
  if (texto is num) return redondearCentesimos(texto.toDouble());
  if (texto is String) return texto.isEmpty ? 0 : evaluarImporte(texto);
  throw const FormatException('Cálculo recurrente inválido.');
}

double _tasa(Map<String, dynamic> mapa, String clave) {
  final valor = mapa[clave];
  if (valor is! num) throw FormatException('Tasa inválida ($clave).');
  return validarTasa(valor.toDouble());
}

String validarComprobante(String dato) {
  if (dato.isEmpty) return dato;
  const prefijo = 'data:image/jpeg;base64,';
  if (!dato.startsWith(prefijo)) {
    throw const FormatException('El comprobante debe ser JPEG.');
  }
  final bytes = base64Decode(dato.substring(prefijo.length));
  if (bytes.length < 4 ||
      bytes[0] != 255 ||
      bytes[1] != 216 ||
      bytes[bytes.length - 2] != 255 ||
      bytes.last != 217) {
    throw const FormatException('Comprobante JPEG inválido.');
  }
  return dato;
}
