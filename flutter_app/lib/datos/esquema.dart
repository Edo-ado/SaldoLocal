import 'package:sqflite/sqflite.dart';

const versionEsquema = 4;
const clave = 'id TEXT NOT NULL CHECK(length(id)>0)';
const porLibro = 'libro TEXT NOT NULL REFERENCES libros(id), $clave';
const primaria = 'PRIMARY KEY(libro,id)';
const moneda =
    "TEXT NOT NULL CHECK(length(moneda)=3 AND moneda NOT GLOB '*[^A-Z]*')";
const cuentaLocal = 'FOREIGN KEY(libro,cuenta) REFERENCES cuentas(libro,id)';
const entero = "typeof(importe)='integer' AND importe>0";
const migraciones = [
  [
    'CREATE TABLE libros ($clave PRIMARY KEY, nombre TEXT NOT NULL CHECK(length(trim(nombre))>0), moneda $moneda)',
    '''CREATE TABLE cuentas ($porLibro, nombre TEXT NOT NULL CHECK(length(trim(nombre))>0),
      moneda $moneda, inicial INTEGER NOT NULL CHECK(typeof(inicial)='integer'), tasa REAL NOT NULL CHECK(tasa>0),
      tipo TEXT NOT NULL, apertura TEXT NOT NULL, incluir INTEGER NOT NULL CHECK(incluir IN (0,1)),
      $primaria, UNIQUE(libro,nombre))''',
  ],
  [
    '''CREATE TABLE metas ($porLibro, nombre TEXT NOT NULL, cuenta TEXT NOT NULL,
      objetivo INTEGER NOT NULL CHECK(objetivo>0), fin TEXT NOT NULL, plan TEXT NOT NULL,
      $primaria, $cuentaLocal)''',
    '''CREATE TABLE movimientos ($porLibro, tipo TEXT NOT NULL CHECK(tipo IN ('ingreso','gasto','transferencia')),
      cuenta TEXT NOT NULL, fecha TEXT NOT NULL, importe INTEGER NOT NULL CHECK($entero),
      tasa REAL NOT NULL CHECK(tasa>0), destino TEXT, recibido INTEGER, tasa_destino REAL,
      categoria TEXT NOT NULL, miembro TEXT NOT NULL, etiqueta TEXT NOT NULL, nota TEXT NOT NULL,
      comprobante TEXT NOT NULL, meta TEXT, $primaria, $cuentaLocal,
      FOREIGN KEY(libro,destino) REFERENCES cuentas(libro,id),
      FOREIGN KEY(libro,meta) REFERENCES metas(libro,id),
      CHECK((tipo='transferencia' AND destino IS NOT NULL AND destino<>cuenta AND
        recibido IS NOT NULL AND typeof(recibido)='integer' AND recibido>=0 AND tasa_destino IS NOT NULL AND tasa_destino>0)
        OR (tipo<>'transferencia' AND destino IS NULL AND recibido IS NULL AND tasa_destino IS NULL)))''',
    'CREATE INDEX movimientos_por_fecha ON movimientos(libro,fecha)',
    '''CREATE TABLE presupuestos ($porLibro, nombre TEXT NOT NULL, limite INTEGER NOT NULL CHECK(limite>0),
      inicio TEXT NOT NULL, fin TEXT NOT NULL CHECK(fin>=inicio), categoria TEXT, filtro TEXT NOT NULL,
      repeticion TEXT NOT NULL, acumular INTEGER NOT NULL CHECK(acumular IN (0,1)), $primaria)''',
    '''CREATE TABLE recurrencias ($porLibro, cuenta TEXT NOT NULL, destino TEXT,
      siguiente TEXT NOT NULL, ancla INTEGER NOT NULL CHECK(ancla BETWEEN 1 AND 31),
      ciclo TEXT NOT NULL CHECK(ciclo IN ('Diaria','Semanal','Mensual')), plantilla TEXT NOT NULL,
      $primaria, $cuentaLocal, FOREIGN KEY(libro,destino) REFERENCES cuentas(libro,id))''',
    '''CREATE TABLE catalogos (libro TEXT NOT NULL REFERENCES libros(id), tipo TEXT NOT NULL
      CHECK(tipo IN ('categoria','miembro','etiqueta')), nombre TEXT NOT NULL, PRIMARY KEY(libro,tipo,nombre))''',
    '''CREATE TABLE recordatorios ($porLibro, mensaje TEXT NOT NULL, fecha_hora TEXT NOT NULL,
      dias INTEGER NOT NULL CHECK(dias IN (0,1,7)), $primaria)''',
    '''CREATE TABLE seleccion (unica INTEGER PRIMARY KEY CHECK(unica=1),
      libro TEXT NOT NULL REFERENCES libros(id))''',
  ],
  ['CREATE TABLE integracion (id TEXT NOT NULL PRIMARY KEY)'],
  [
    '''CREATE TABLE iconos_libro (
      libro TEXT NOT NULL PRIMARY KEY REFERENCES libros(id) ON DELETE CASCADE,
      icono TEXT NOT NULL CHECK(length(icono)>0))''',
  ],
];

Future<void> migrar(Database db, int anterior, int nueva) async {
  for (var i = anterior; i < nueva; i++) {
    for (final sentencia in migraciones[i]) {
      await db.execute(sentencia);
    }
  }
}

Future<Database> abrirBase(DatabaseFactory factory, String ruta) =>
    factory.openDatabase(
      ruta,
      options: OpenDatabaseOptions(
        version: versionEsquema,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) => migrar(db, 0, version),
        onUpgrade: migrar,
      ),
    );
