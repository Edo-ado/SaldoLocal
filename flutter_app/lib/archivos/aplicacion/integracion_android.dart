import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class IntegracionAndroid {
  static const _canal = MethodChannel('saldo/integracion');
  static final bloqueo = ValueNotifier<bool?>(null);

  Future<String?> datosWebView() async =>
      Platform.isAndroid ? _canal.invokeMethod<String>('datosWebView') : null;

  Future<String?> elegirTexto() async {
    _requiereAndroid();
    final bytes = await _canal.invokeMethod<Uint8List>('elegir', {
      'mime': '*/*',
    });
    return bytes == null ? null : utf8.decode(bytes);
  }

  Future<bool> exportar(String nombre, String contenido) async {
    _requiereAndroid();
    final bytes = utf8.encode(contenido);
    if (bytes.length > 20 * 1024 * 1024) {
      throw const FormatException('La exportación supera el límite de 20 MiB.');
    }
    final mime = nombre.endsWith('.csv') ? 'text/csv' : 'application/json';
    return await _canal.invokeMethod<bool>('exportar', {
          'nombre': nombre,
          'mime': mime,
          'bytes': bytes,
        }) ??
        false;
  }

  Future<String?> elegirImagen() async {
    _requiereAndroid();
    final bytes = await _canal.invokeMethod<Uint8List>('imagen');
    return bytes == null
        ? null
        : 'data:image/jpeg;base64,${base64Encode(bytes)}';
  }

  Future<bool> bloqueoActivo() async =>
      Platform.isAndroid &&
      (await _canal.invokeMethod<bool>('bloqueoActivo') ?? false);

  Future<bool> autenticar() async =>
      await _canal.invokeMethod<bool>('autenticar') ?? false;

  Future<bool> configurarBloqueo() async {
    _requiereAndroid();
    final cambio =
        await _canal.invokeMethod<bool>('configurarBloqueo') ?? false;
    if (cambio) bloqueo.value = await bloqueoActivo();
    return cambio;
  }

  void _requiereAndroid() {
    if (!Platform.isAndroid) {
      throw const FormatException('Esta función está disponible en Android.');
    }
  }
}
