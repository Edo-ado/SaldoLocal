part of 'repositorio_sqlite.dart';

extension RepositorioArchivos on RepositorioSqlite {
  Future<bool> necesitaMigrarWebView() => _db.transaction(_sinMigrar);

  Future<bool> _sinMigrar(Transaction tx) async =>
      (await tx.query(
        'integracion',
        where: 'id=?',
        whereArgs: ['saldo-v1'],
        limit: 1,
      )).isEmpty &&
      (await tx.query('libros', columns: ['id'], limit: 1)).isEmpty;

  Future<bool> migrarWebView(CopiaV1 copia) async {
    var completada = false;
    await _escribir((tx) async {
      if (!await _sinMigrar(tx)) return;
      await _insertarCopia(tx, copia);
      await tx.insert('integracion', {'id': 'saldo-v1'});
      completada = true;
    });
    return completada;
  }

  Future<List<({String libro, String id})>> restaurarCopia(
    CopiaV1 copia,
  ) async {
    late List<({String libro, String id})> avisos;
    await _escribir((tx) async {
      avisos = [
        for (final r in await tx.query(
          'recordatorios',
          columns: ['libro', 'id'],
        ))
          (libro: r['libro'] as String, id: r['id'] as String),
      ];
      final lote = tx.batch();
      for (final tabla in ordenCopia.reversed) {
        lote.delete(tabla);
      }
      await lote.commit(noResult: true);
      await _insertarCopia(tx, copia);
      await tx.insert('integracion', {
        'id': 'saldo-v1',
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    });
    return avisos;
  }

  Future<void> _insertarCopia(Transaction tx, CopiaV1 copia) async {
    final lote = tx.batch();
    for (final tabla in ordenCopia) {
      for (final fila in copia.filas[tabla]!) {
        lote.insert(tabla, fila);
      }
    }
    await lote.commit(noResult: true);
  }

  Future<void> importarCsv(String libro, List<List<String>> filas) =>
      _escribir((tx) async {
        final cuentas = await _cuentas(tx, libro);
        final lote = tx.batch();
        for (final movimiento in prepararCsv(filas, cuentas)) {
          lote.insert('movimientos', _valores(libro, movimiento));
        }
        await lote.commit(noResult: true);
      });

  Future<String> exportarCopia() => _db.transaction((tx) async {
    final libros = await tx.query('libros', orderBy: 'rowid');
    if (libros.isEmpty) {
      throw const FormatException('Creá un libro antes de guardar una copia.');
    }
    final seleccion = await tx.query('seleccion', limit: 1);
    final activos = seleccion.firstOrNull?['libro'] ?? libros.first['id'];
    return jsonEncode({
      'version': 1,
      'active': activos,
      'books': [for (final libro in libros) await _exportarLibro(tx, libro)],
    });
  });

  Future<FilaCopia> _exportarLibro(Transaction tx, FilaCopia libro) async {
    final id = libro['id'];
    Future<List<FilaCopia>> filas(String tabla) =>
        tx.query(tabla, where: 'libro=?', whereArgs: [id], orderBy: 'rowid');
    final catalogos = await filas('catalogos');
    List<Object?> catalogo(String tipo) => catalogos
        .where((fila) => fila['tipo'] == tipo)
        .map((fila) => fila['nombre'])
        .toList();
    num unidades(Object? valor) => (valor as int) / 100;
    String inversa(Map<String, String> mapa, Object? valor) =>
        mapa.entries.singleWhere((par) => par.value == valor).key;
    return {
      'id': id,
      'name': libro['nombre'],
      'base': libro['moneda'],
      'categories': catalogo('categoria'),
      'members': catalogo('miembro'),
      'tags': catalogo('etiqueta'),
      'accounts': [
        for (final a in await filas('cuentas'))
          {
            'id': a['id'],
            'name': a['nombre'],
            'currency': a['moneda'],
            'initial': unidades(a['inicial']),
            'rate': a['tasa'],
            'kind': a['tipo'],
            'opened': a['apertura'],
            'included': a['incluir'] == 1,
          },
      ],
      'entries': [
        for (final m in await filas('movimientos'))
          {
            'id': m['id'],
            'type': inversa(tiposV1, m['tipo']),
            'account': m['cuenta'],
            'to': m['destino'] ?? '',
            'date': m['fecha'],
            'value': unidades(m['importe']),
            'rate': m['tasa'],
            'destRate': m['tasa_destino'] ?? 1,
            'received': unidades(m['recibido'] ?? 0),
            'category': m['categoria'],
            'member': m['miembro'],
            'tag': m['etiqueta'],
            'note': m['nota'],
            'photo': m['comprobante'],
            'goal': m['meta'] ?? '',
          },
      ],
      'goals': [
        for (final m in await filas('metas'))
          {
            'id': m['id'],
            'name': m['nombre'],
            'account': m['cuenta'],
            'limit': unidades(m['objetivo']),
            'end': m['fin'],
            'plan': inversa(planesV1, m['plan']),
          },
      ],
      'budgets': [
        for (final p in await filas('presupuestos'))
          {
            'id': p['id'],
            'name': p['nombre'],
            'limit': unidades(p['limite']),
            'start': p['inicio'],
            'end': p['fin'],
            'category': p['categoria'] ?? '',
            'match': p['filtro'],
            'repeat': inversa(periodosV1, p['repeticion']),
            'carry': p['acumular'] == 1 ? 'Sí' : 'No',
          },
      ],
      'schedules': [
        for (final r in await filas('recurrencias')) _exportarRecurrencia(r),
      ],
      'reminders': [
        for (final r in await filas('recordatorios'))
          {
            'id': r['id'],
            'note': r['mensaje'],
            'days': r['dias'],
            'when': DateTime.fromMillisecondsSinceEpoch(
              int.parse(r['fecha_hora'] as String),
              isUtc: true,
            ).toIso8601String(),
          },
      ],
    };
  }

  FilaCopia _exportarRecurrencia(FilaCopia r) {
    final p = jsonDecode(r['plantilla'] as String) as Map<String, dynamic>;
    return {
      'id': r['id'],
      'next': r['siguiente'],
      'anchor': r['ancla'],
      'cycle': r['ciclo'],
      'data': {
        'account': r['cuenta'],
        'to': r['destino'] ?? '',
        'date': r['siguiente'],
        'type': tiposV1.entries
            .singleWhere((par) => par.value == p['tipo'])
            .key,
        'value': (p['importe'] as int) / 100,
        'fee': (p['comision'] as int) / 100,
        'feeCategory': p['categoriaComision'] ?? 'Comisión',
        'category': p['categoria'],
        'note': p['nota'],
        'member': p['miembro'] ?? 'Yo',
        'tag': p['etiqueta'] ?? '',
      },
    };
  }
}
