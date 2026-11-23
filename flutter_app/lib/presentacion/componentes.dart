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

/// Logotipo "S" inclinado con sombra naranja de la primera versión.
class MarcaSaldo extends StatelessWidget {
  const MarcaSaldo({super.key});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 8,
    children: [
      Transform.rotate(
        angle: -0.0873,
        child: Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: Color(0xFF673BBF),
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(11),
              topRight: Radius.circular(11),
              bottomRight: Radius.circular(11),
              bottomLeft: Radius.circular(4),
            ),
            boxShadow: [
              BoxShadow(color: Color(0xFFFFBB88), offset: Offset(3, 3)),
            ],
          ),
          child: const Text(
            'S',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 16,
            ),
          ),
        ),
      ),
      const Flexible(
        child: Text(
          'Saldo Local',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    ],
  );
}

/// Panel degradado morado con anillo y moneda decorativos.
class PanelSaldo extends StatelessWidget {
  const PanelSaldo({
    super.key,
    required this.etiqueta,
    required this.importe,
    this.detalle,
    this.divisiones = const [],
  });
  final String etiqueta, importe;
  final String? detalle;
  final List<(String, String)> divisiones;

  @override
  Widget build(BuildContext context) {
    const claro = Color(0xFFFFF4FF);
    return Container(
      margin: const EdgeInsets.only(top: 10, bottom: 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(23),
        gradient: const LinearGradient(
          colors: [Color(0xFF4C299D), Color(0xFF733AC0), Color(0xFF9952BD)],
          stops: [0, 0.7, 1],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1849277A),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            right: -40,
            top: -112,
            child: Container(
              width: 215,
              height: 215,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0x14FFFFFF), width: 22),
              ),
            ),
          ),
          Positioned(
            right: 25,
            top: 22,
            child: Transform.rotate(
              angle: 0.4,
              child: Container(
                width: 32,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFFFDD88),
                  border: Border.all(color: const Color(0xFFFFC371), width: 3),
                  boxShadow: const [
                    BoxShadow(color: Color(0xFFDC944B), offset: Offset(4, 4)),
                    BoxShadow(color: Color(0xFFFFD583), offset: Offset(8, 8)),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 21, 20, 21),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  etiqueta,
                  style: const TextStyle(
                    color: claro,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 5, bottom: 14, right: 39),
                  child: ImporteAnimado(
                    importe,
                    estilo: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -1.5,
                    ),
                  ),
                ),
                if (detalle != null)
                  Text(
                    detalle!,
                    style: const TextStyle(color: claro, fontSize: 14),
                  ),
                if (divisiones.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.only(top: 11),
                    decoration: const BoxDecoration(
                      border: Border(top: BorderSide(color: Color(0x42FFFFFF))),
                    ),
                    child: Row(
                      spacing: 14,
                      children: [
                        for (final (nombre, valor) in divisiones)
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  nombre,
                                  style: const TextStyle(
                                    color: claro,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  valor,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum TonoFila { neutro, positivo, negativo, transferencia }

/// Fila tipo tarjeta: icono en caja, título con detalle y monto a la derecha.
class FilaSaldo extends StatelessWidget {
  const FilaSaldo({
    super.key,
    required this.icono,
    required this.titulo,
    required this.detalle,
    required this.monto,
    required this.alTocar,
    this.tono = TonoFila.neutro,
  });
  final String icono, titulo, detalle, monto;
  final VoidCallback alTocar;
  final TonoFila tono;

  @override
  Widget build(BuildContext context) {
    final (fondo, color) = switch (tono) {
      TonoFila.negativo => (const Color(0xFFFFE1E8), rosaSaldo),
      TonoFila.positivo => (const Color(0xFFD4F5EB), mentaSaldo),
      _ => (const Color(0xFFECE2FF), const Color(0xFF6530AD)),
    };
    final colorMonto = switch (tono) {
      TonoFila.negativo => rosaSaldo,
      TonoFila.positivo => mentaSaldo,
      TonoFila.transferencia => moradoSaldo,
      TonoFila.neutro => tintaSaldo,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: alTocar,
          child: Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: lineaSaldo),
            ),
            child: Row(
              spacing: 10,
              children: [
                Container(
                  width: 34,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: fondo,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Text(
                    icono,
                    style: TextStyle(color: color, fontSize: 18),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titulo,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      if (detalle.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            detalle,
                            style: const TextStyle(
                              color: apagadoSaldo,
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Flexible(
                  child: Text(
                    monto,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      color: colorMonto,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Baldosa del menú Organizar: icono pastel y nombre.
class BaldosaSaldo extends StatelessWidget {
  const BaldosaSaldo({
    super.key,
    required this.icono,
    required this.titulo,
    required this.fondo,
    required this.alTocar,
  });
  final String icono, titulo;
  final Color fondo;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: alTocar,
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: lineaSaldo),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Container(
              width: 35,
              height: 35,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: fondo,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Text(icono, style: const TextStyle(fontSize: 19)),
            ),
            Text(
              titulo,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    ),
  );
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
