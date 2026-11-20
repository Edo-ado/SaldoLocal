typedef Libro = ({String id, String nombre, String moneda});
typedef Cuenta = ({
  String id,
  String nombre,
  String moneda,
  int saldoInicial,
  double tasa,
  String tipo,
  String apertura,
  bool incluir,
});

abstract interface class RepositorioLibros {
  Future<void> crearLibro(Libro libro);
  Future<List<Libro>> libros();
  Future<void> crearCuenta(String libro, Cuenta cuenta);
  Future<List<Cuenta>> cuentas(String libro);
}
