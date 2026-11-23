import 'dart:io';

import 'package:flutter/services.dart';

class AvisosAndroid {
  static const _canal = MethodChannel('saldo/recordatorios');

  Future<bool> permitido() async =>
      Platform.isAndroid &&
      (await _canal.invokeMethod<bool>('permitido') ?? false);

  Future<void> sincronizar([String? libro, String? id]) async {
    if (Platform.isAndroid) {
      await _canal.invokeMethod<void>('sincronizar', {
        'libro': libro,
        'id': id,
      });
    }
  }

  Future<void> solicitarPermiso() async {
    if (Platform.isAndroid) await _canal.invokeMethod<void>('solicitarPermiso');
  }

  Future<void> cancelar(String libro, String id) async {
    if (Platform.isAndroid) {
      await _canal.invokeMethod<void>('cancelar', {'libro': libro, 'id': id});
    }
  }
}
