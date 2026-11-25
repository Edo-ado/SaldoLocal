const maximoCentesimos = 9007199254740991;

int redondearCentesimos(double unidades) {
  final escalado = (unidades + 2.220446049250313e-16) * 100;
  if (!escalado.isFinite || escalado.abs() > maximoCentesimos + 1.0) {
    throw const FormatException('El importe queda fuera del rango admitido.');
  }

  // Math.round de JavaScript resuelve los empates hacia +infinito.
  final inferior = escalado.floor();
  final resultado = inferior + (escalado - inferior >= 0.5 ? 1 : 0);
  if (resultado.abs() > maximoCentesimos) {
    throw const FormatException('El importe queda fuera del rango admitido.');
  }
  return resultado;
}

int evaluarImporte(String expresion) {
  final texto = expresion.trim().replaceAll(',', '.').replaceAll(' ', '');
  if (!RegExp(r'^-?\d+(?:\.\d+)?(?:[+*/-]\d+(?:\.\d+)?)*$').hasMatch(texto)) {
    throw const FormatException('Ingresá un importe o una operación válida.');
  }
  final fichas = RegExp(r'^-?\d+(?:\.\d+)?|[+*/-]|\d+(?:\.\d+)?')
      .allMatches(texto)
      .map((m) => m.group(0)!)
      .toList();
  var termino = double.parse(fichas.first);
  var suma = 0.0;
  for (var i = 1; i < fichas.length; i += 2) {
    final valor = double.parse(fichas[i + 1]);
    switch (fichas[i]) {
      case '*':
        termino *= valor;
      case '/':
        termino /= valor;
      case '+':
        suma += termino;
        termino = valor;
      case '-':
        suma += termino;
        termino = -valor;
    }
  }
  return redondearCentesimos(suma + termino);
}

double validarTasa(double tasa) {
  if (!tasa.isFinite || tasa <= 0) {
    throw const FormatException('Tipo de cambio inválido.');
  }
  return tasa;
}

int convertirImporte(int centesimos, double origen, double destino) =>
    redondearCentesimos(
      (centesimos / 100) * validarTasa(origen) / validarTasa(destino),
    );

String formatearImporte(int centesimos) {
  final magnitud = centesimos.abs();
  final signo = centesimos < 0 ? '-' : '';
  return '$signo${magnitud ~/ 100}.${(magnitud % 100).toString().padLeft(2, '0')}';
}

const _simbolosMoneda = {
  'CRC': '₡',
  'USD': r'$',
  'EUR': '€',
  'GBP': '£',
  'JPY': '¥',
  'CNY': 'CN¥',
  'INR': '₹',
  'KRW': '₩',
  'PYG': '₲',
  'BRL': r'R$',
  'MXN': r'MX$',
  'CAD': r'CA$',
  'ARS': r'AR$',
  'CLP': r'CL$',
  'COP': r'COL$',
  'UYU': r'$U',
  'DOP': r'RD$',
  'NIO': r'C$',
  'PEN': 'S/',
  'GTQ': 'Q',
  'HNL': 'L',
  'PAB': 'B/.',
  'BOB': 'Bs',
};

/// Símbolo de la moneda ("₡" para CRC); sin símbolo conocido, el código.
String simboloMoneda(String codigo) => _simbolosMoneda[codigo] ?? codigo;

/// Importe con el símbolo de su moneda: "₡18500.00" o "CHF 18500.00".
String dineroMoneda(String codigo, int centesimos) {
  final simbolo = simboloMoneda(codigo);
  final espacio = simbolo == codigo ? ' ' : '';
  return '$simbolo$espacio${formatearImporte(centesimos)}';
}
