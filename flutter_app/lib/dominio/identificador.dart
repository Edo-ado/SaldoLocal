import 'dart:math';

/// El llamador conserva el ID al reintentar la misma operación.
String nuevoIdentificador() {
  final fuente = Random.secure();
  return List.generate(
    16,
    (_) => fuente.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}
