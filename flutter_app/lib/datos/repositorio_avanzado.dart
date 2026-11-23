part of 'repositorio_sqlite.dart';

extension RepositorioAvanzado on RepositorioSqlite {
  Future<List<Presupuesto>> presupuestos(String libro) async => [
    for (final fila in await _db.query(
      'presupuestos',
      where: 'libro=?',
      whereArgs: [libro],
      orderBy: 'nombre,id',
    ))
      (
        id: fila['id'] as String,
        nombre: fila['nombre'] as String,
        limite: fila['limite'] as int,
        inicio: fila['inicio'] as String,
        fin: fila['fin'] as String,
        categoria: fila['categoria'] as String?,
        excluir: fila['filtro'] == 'Excluir',
        periodo: PeriodoPresupuesto.values.byName(fila['repeticion'] as String),
        acumular: fila['acumular'] == 1,
      ),
  ];

  Future<void> guardarPresupuesto(
    String libro,
    Presupuesto plan, {
    bool editar = false,
  }) => _escribir((tx) async {
    if (plan.limite <= 0 ||
        validarFecha(plan.fin).compareTo(validarFecha(plan.inicio)) < 0) {
      throw const FormatException(
        'Revisá el límite y las fechas del presupuesto.',
      );
    }
    final valores = {
      'libro': libro,
      'id': plan.id,
      'nombre': _nombre(plan.nombre),
      'limite': plan.limite,
      'inicio': plan.inicio,
      'fin': plan.fin,
      'categoria': plan.categoria,
      'filtro': plan.excluir ? 'Excluir' : 'Incluir',
      'repeticion': plan.periodo.name,
      'acumular': plan.acumular ? 1 : 0,
    };
    if (editar) {
      final filas = await tx.update(
        'presupuestos',
        valores,
        where: 'libro=? AND id=?',
        whereArgs: [libro, plan.id],
      );
      if (filas != 1) throw const ConflictoDeDatos();
    } else {
      await tx.insert('presupuestos', valores);
    }
  });

  Future<List<Meta>> metas(String libro) async => [
    for (final fila in await _db.query(
      'metas',
      where: 'libro=?',
      whereArgs: [libro],
      orderBy: 'nombre,id',
    ))
      (
        id: fila['id'] as String,
        nombre: fila['nombre'] as String,
        cuenta: fila['cuenta'] as String,
        objetivo: fila['objetivo'] as int,
        fin: fila['fin'] as String,
        plan: PlanMeta.values.byName(fila['plan'] as String),
      ),
  ];

  Future<void> crearMeta(String libro, Meta meta) => _escribir((tx) async {
    if (meta.objetivo <= 0) {
      throw const FormatException('El objetivo debe ser positivo.');
    }
    await tx.insert('metas', {
      'libro': libro,
      'id': meta.id,
      'nombre': _nombre(meta.nombre),
      'cuenta': meta.cuenta,
      'objetivo': meta.objetivo,
      'fin': validarFecha(meta.fin),
      'plan': meta.plan.name,
    });
  });

  static const _ciclos = {
    Ciclo.diario: 'Diaria',
    Ciclo.semanal: 'Semanal',
    Ciclo.mensual: 'Mensual',
  };

  Recurrencia _leerRecurrencia(Map<String, Object?> fila) {
    final plantilla =
        jsonDecode(fila['plantilla'] as String) as Map<String, dynamic>;
    return (
      id: fila['id'] as String,
      cuenta: fila['cuenta'] as String,
      destino: fila['destino'] as String?,
      siguiente: fila['siguiente'] as String,
      ancla: fila['ancla'] as int,
      ciclo: _ciclos.entries.singleWhere((e) => e.value == fila['ciclo']).key,
      tipo: TipoMovimiento.values.byName(plantilla['tipo'] as String),
      importe: plantilla['importe'] as int,
      comision: plantilla['comision'] as int,
      categoria: plantilla['categoria'] as String,
      nota: plantilla['nota'] as String,
      miembro: plantilla['miembro'] as String? ?? 'Yo',
      etiqueta: plantilla['etiqueta'] as String? ?? '',
      categoriaComision:
          plantilla['categoriaComision'] as String? ?? 'Comisión',
    );
  }

  Future<List<Recurrencia>> recurrencias(String libro) async =>
      (await _db.query(
        'recurrencias',
        where: 'libro=?',
        whereArgs: [libro],
        orderBy: 'siguiente,id',
      )).map(_leerRecurrencia).toList();

  List<Movimiento> _ocurrencia(
    List<Cuenta> cuentas,
    Recurrencia r,
    String fecha,
  ) => prepararMovimiento(
    cuentas,
    (tipo: r.tipo, cuenta: r.cuenta, destino: r.destino),
    id: nuevoIdentificador(),
    fecha: fecha,
    importe: r.importe,
    comision: r.comision,
    categoria: r.categoria,
    nota: r.nota,
    miembro: r.miembro,
    etiqueta: r.etiqueta,
    categoriaComision: r.categoriaComision,
  );

  Future<void> crearRecurrencia(String libro, Recurrencia r, String hoy) =>
      _escribir((tx) async {
        if (r.siguiente.compareTo('1900-01-01') < 0) {
          throw const FormatException(
            'La fecha inicial debe ser de 1900 o posterior.',
          );
        }
        final cuentas = await _cuentas(tx, libro);
        _ocurrencia(cuentas, r, r.siguiente);
        await tx.insert('recurrencias', {
          'libro': libro,
          'id': r.id,
          'cuenta': r.cuenta,
          'destino': r.destino,
          'siguiente': r.siguiente,
          'ancla': r.ancla,
          'ciclo': _ciclos[r.ciclo],
          'plantilla': jsonEncode({
            'tipo': r.tipo.name,
            'importe': r.importe,
            'comision': r.comision,
            'categoria': r.categoria,
            'nota': r.nota,
            'miembro': r.miembro,
            'etiqueta': r.etiqueta,
            'categoriaComision': r.categoriaComision,
          }),
        });
        await _generar(tx, libro, r, cuentas, hoy);
      });

  Future<void> _generar(
    Transaction tx,
    String libro,
    Recurrencia r,
    List<Cuenta> cuentas,
    String hoy,
  ) async {
    var fecha = r.siguiente;
    if (fecha.compareTo(hoy) > 0) return;
    final lote = tx.batch();
    do {
      for (final m in _ocurrencia(cuentas, r, fecha)) {
        lote.insert('movimientos', _valores(libro, m));
      }
      fecha = avanzarFecha(fecha, r.ciclo, r.ancla);
    } while (fecha.compareTo(hoy) <= 0);
    lote.update(
      'recurrencias',
      {'siguiente': fecha},
      where: 'libro=? AND id=?',
      whereArgs: [libro, r.id],
    );
    await lote.commit(noResult: true);
  }

  Future<void> procesarVencidos(String hoy) => _escribir((tx) async {
    validarFecha(hoy);
    final filas = await tx.query(
      'recurrencias',
      where: 'siguiente<=?',
      whereArgs: [hoy],
      orderBy: 'libro,rowid',
    );
    final porLibro = <String, List<Cuenta>>{};
    for (final fila in filas) {
      final libro = fila['libro'] as String;
      final cuentas = porLibro[libro] ??= await _cuentas(tx, libro);
      await _generar(tx, libro, _leerRecurrencia(fila), cuentas, hoy);
    }
  });

  Future<void> quitarRecurrencia(String libro, String id) =>
      _escribir((tx) async {
        await tx.delete(
          'recurrencias',
          where: 'libro=? AND id=?',
          whereArgs: [libro, id],
        );
      });

  Future<List<Recordatorio>> recordatorios(String libro) async => [
    for (final fila in await _db.query(
      'recordatorios',
      where: 'libro=?',
      whereArgs: [libro],
      orderBy: 'fecha_hora,id',
    ))
      (
        id: fila['id'] as String,
        mensaje: fila['mensaje'] as String,
        fecha: DateTime.fromMillisecondsSinceEpoch(
          int.parse(fila['fecha_hora'] as String),
        ),
        dias: fila['dias'] as int,
      ),
  ];

  Future<void> crearRecordatorio(String libro, Recordatorio r) =>
      _escribir((tx) async {
        if (!r.fecha.isAfter(DateTime.now()) || ![0, 1, 7].contains(r.dias)) {
          throw const FormatException('Elegí una fecha y hora futuras.');
        }
        await tx.insert('recordatorios', {
          'libro': libro,
          'id': r.id,
          'mensaje': _nombre(r.mensaje),
          'fecha_hora': r.fecha.millisecondsSinceEpoch.toString(),
          'dias': r.dias,
        });
      });

  Future<void> quitarRecordatorio(String libro, String id) =>
      _escribir((tx) async {
        await tx.delete(
          'recordatorios',
          where: 'libro=? AND id=?',
          whereArgs: [libro, id],
        );
      });
}
