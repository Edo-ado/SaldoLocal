import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:saldolocal_flutter/dominio/fechas.dart';
import 'package:saldolocal_flutter/dominio/importes.dart';
import 'package:saldolocal_flutter/libros/dominio/libros.dart';
import 'package:saldolocal_flutter/libros/dominio/saldos.dart';
import 'package:saldolocal_flutter/movimientos/dominio/movimiento.dart';

void main() {
  test(
    'Compara precedencia, errores, tasas, redondeo y fechas con model.js',
    () async {
      final salida = await Process.run('node', [
        'test/referencia_financiera.cjs',
      ]);
      expect(salida.exitCode, 0, reason: salida.stderr.toString());
      final referencia =
          jsonDecode(salida.stdout as String) as Map<String, dynamic>;
      for (final [String expresion, esperado]
          in referencia['importes'] as List) {
        if (esperado == null) {
          expect(
            () => evaluarImporte(expresion),
            throwsFormatException,
            reason: expresion,
          );
        } else {
          expect(evaluarImporte(expresion), esperado, reason: expresion);
        }
      }

      const Cuenta origen = (
        id: 'origen',
        nombre: 'Origen',
        moneda: 'CRC',
        saldoInicial: 10000,
        tasa: 1,
        tipo: 'Banco',
        apertura: '2026-02-01',
        incluir: true,
      );
      const Cuenta usd = (
        id: 'usd',
        nombre: 'USD',
        moneda: 'USD',
        saldoInicial: 0,
        tasa: 550,
        tipo: 'Banco',
        apertura: '2026-02-01',
        incluir: true,
      );
      const historica = 500.0;
      final recibido = convertirImporte(178200, 1, historica);
      expect([
        [historica, recibido],
        [historica, recibido],
      ], referencia['cambio']);
      expect(() => convertirImporte(100, 1, 0), throwsFormatException);

      final m = Movimiento(
        id: 'traslado',
        tipo: TipoMovimiento.transferencia,
        cuenta: 'origen',
        destino: 'usd',
        fecha: '2026-02-28',
        importe: 178200,
        tasa: 1,
        tasaDestino: historica,
        recibido: recibido,
        categoria: 'Transferencia',
      );
      final saldos = [
        for (final dia in ['2026-01-31', '2026-02-27', '2026-02-28'])
          Saldos([origen, usd], [m], dia).de('origen'),
      ];
      expect(saldos, referencia['saldos']);

      final fechas = referencia['fechas'] as List;
      expect(fechas, [
        ['2024-02-29', true],
        ['2026-02-29', true],
        ['2026-2-01', false],
        ['2026-02-30', true],
      ]);
      expect(validarFecha('2024-02-29'), '2024-02-29');
      for (final dia in ['2026-02-29', '2026-2-01', '2026-02-30']) {
        expect(() => validarFecha(dia), throwsFormatException, reason: dia);
      }
    },
  );
}
