import 'dart:convert';

import 'package:flutter/material.dart';

import '../../presentacion/formularios.dart';
import '../aplicacion/integracion_android.dart';

class ComprobanteCampo extends StatefulWidget {
  const ComprobanteCampo({
    super.key,
    required this.inicial,
    required this.cambiar,
  });
  final String inicial;
  final ValueChanged<String> cambiar;

  @override
  State<ComprobanteCampo> createState() => _ComprobanteCampoState();
}

class _ComprobanteCampoState extends State<ComprobanteCampo> {
  late String _dato = widget.inicial;
  String? _error;
  bool _ocupado = false;

  Future<void> _elegir() async {
    setState(() {
      _error = null;
      _ocupado = true;
    });
    try {
      final nuevo = await IntegracionAndroid().elegirImagen();
      if (nuevo != null && mounted) {
        setState(() {
          _dato = nuevo;
        });
        widget.cambiar(nuevo);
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
          _ocupado = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      if (_dato.isNotEmpty)
        Image.memory(
          base64Decode(_dato.split(',').last),
          height: 140,
          fit: BoxFit.contain,
          semanticLabel: 'Comprobante adjunto',
          errorBuilder: (context, error, traza) =>
              const Text('No se pudo mostrar el comprobante'),
        ),
      if (_error != null) Text(_error!),
      OutlinedButton.icon(
        icon: const Icon(Icons.image_outlined),
        label: Text(
          _dato.isEmpty ? 'Adjuntar comprobante' : 'Reemplazar comprobante',
        ),
        onPressed: _ocupado ? null : _elegir,
      ),
      if (_dato.isNotEmpty)
        TextButton(
          onPressed: _ocupado
              ? null
              : () {
                  setState(() {
                    _dato = '';
                  });
                  widget.cambiar('');
                },
          child: const Text('Quitar comprobante'),
        ),
    ],
  );
}
