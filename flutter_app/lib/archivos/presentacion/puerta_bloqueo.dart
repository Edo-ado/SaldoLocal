import 'dart:io';

import 'package:flutter/material.dart';

import '../../presentacion/formularios.dart';
import '../aplicacion/integracion_android.dart';

class PuertaBloqueo extends StatefulWidget {
  const PuertaBloqueo({super.key, required this.child});
  final Widget child;
  @override
  State<PuertaBloqueo> createState() => _PuertaBloqueoState();
}

class _PuertaBloqueoState extends State<PuertaBloqueo> {
  final integracion = IntegracionAndroid();
  late final AppLifecycleListener _ciclo;
  bool? _activo;
  bool _autorizado = false;
  bool _mostrarContenido = false;
  bool _solicitando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _ciclo = AppLifecycleListener(onPause: _ocultar, onResume: _volver);
    if (Platform.isAndroid) {
      IntegracionAndroid.bloqueo.addListener(_configurado);
      _consultar();
    }
  }

  @override
  void dispose() {
    IntegracionAndroid.bloqueo.removeListener(_configurado);
    _ciclo.dispose();
    super.dispose();
  }

  Future<void> _consultar() async {
    try {
      final activo = await integracion.bloqueoActivo();
      if (!mounted) return;
      setState(() {
        _activo = activo;
        _error = null;
        _mostrarContenido = !activo;
      });
      if (activo) await _desbloquear();
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = mensajeError(e);
        });
      }
    }
  }

  void _configurado() {
    if (!mounted) return;
    setState(() {
      _activo = IntegracionAndroid.bloqueo.value;
      _autorizado = true;
      _error = null;
    });
  }

  void _ocultar() {
    if (mounted && _activo == true) {
      FocusManager.instance.primaryFocus?.unfocus();
      setState(() {
        _autorizado = false;
      });
    }
  }

  void _volver() {
    if (_activo == true && !_autorizado) _desbloquear();
  }

  Future<void> _desbloquear() async {
    if (_solicitando || !mounted) return;
    setState(() {
      _solicitando = true;
      _error = null;
    });
    try {
      final autorizado = await integracion.autenticar();
      if (mounted) {
        setState(() {
          _autorizado = autorizado;
          if (autorizado) _mostrarContenido = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = mensajeError(e);
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _solicitando = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!Platform.isAndroid) return widget.child;
    final visible = _activo == false || _autorizado;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_mostrarContenido)
          ExcludeFocus(
            excluding: !visible,
            child: Offstage(offstage: !visible, child: widget.child),
          ),
        if (!visible)
          Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 12,
                  children: [
                    const Icon(Icons.lock_outline, size: 40),
                    const Text('Saldo Local'),
                    if (_error != null)
                      Text(_error!, textAlign: TextAlign.center),
                    if (_activo == null && _error == null || _solicitando)
                      const CircularProgressIndicator()
                    else
                      FilledButton(
                        onPressed: _activo == null ? _consultar : _desbloquear,
                        child: Text(
                          _activo == null ? 'Reintentar' : 'Desbloquear',
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
