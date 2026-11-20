String validarFecha(String fecha) {
  final valor = DateTime.tryParse(fecha);
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(fecha) ||
      valor == null ||
      valor.year < 1 ||
      fechaLocal(valor) != fecha) {
    throw const FormatException(
      'Ingresá una fecha válida con formato AAAA-MM-DD.',
    );
  }
  return fecha;
}

String fechaLocal(DateTime fecha) =>
    '${fecha.year.toString().padLeft(4, '0')}-'
    '${fecha.month.toString().padLeft(2, '0')}-'
    '${fecha.day.toString().padLeft(2, '0')}';
