import 'package:flutter/material.dart';

import 'tema.dart';

class IconoSuave extends StatelessWidget {
  const IconoSuave(this.icono, {super.key, this.color, this.fondo});
  final IconData icono;
  final Color? color, fondo;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: fondo ?? colores.primaryContainer,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(icono, size: 20, color: color ?? colores.onPrimaryContainer),
    );
  }
}

class MensajeInterfaz extends StatelessWidget {
  const MensajeInterfaz(this.texto, this.icono, {super.key, this.accion});
  final String texto;
  final IconData icono;
  final Widget? accion;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconoSuave(icono),
          const SizedBox(height: 12),
          Text(texto, textAlign: TextAlign.center),
          ?accion,
        ],
      ),
    ),
  );
}

class ImporteAnimado extends StatelessWidget {
  const ImporteAnimado(this.texto, {super.key, this.estilo});
  final String texto;
  final TextStyle? estilo;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: duracionInterfaz(context),
    layoutBuilder: (actual, anteriores) => actual ?? const SizedBox.shrink(),
    transitionBuilder: (child, animacion) =>
        FadeTransition(opacity: animacion, child: child),
    child: Text(texto, key: ValueKey(texto), style: estilo),
  );
}
