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
  Future<String?> libroActivo();
  Future<void> seleccionarLibro(String id);
  Future<void> renombrarLibro(String id, String nombre);
  Future<void> crearCuenta(String libro, Cuenta cuenta);
  Future<List<Cuenta>> cuentas(String libro);
  Future<void> editarCuenta(String libro, Cuenta cuenta);
}
