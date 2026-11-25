import 'package:flutter/material.dart';

import '../dominio/fechas.dart';
import '../movimientos/dominio/periodo.dart';
import 'tema.dart';

/// Abre un menú con calendario para elegir una semana, quincena o mes.
Future<({ModoPeriodo modo, Periodo periodo})?> elegirPeriodo(
  BuildContext context, {
  required ModoPeriodo modo,
  required Periodo periodo,
}) => showModalBottomSheet<({ModoPeriodo modo, Periodo periodo})>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => _HojaPeriodo(modo: modo, periodo: periodo),
);

class _HojaPeriodo extends StatefulWidget {
  const _HojaPeriodo({required this.modo, required this.periodo});
  final ModoPeriodo modo;
  final Periodo periodo;

  @override
  State<_HojaPeriodo> createState() => _HojaPeriodoState();
}

class _HojaPeriodoState extends State<_HojaPeriodo> {
  late ModoPeriodo _modo = widget.modo;
  late DateTime _ancla = DateTime.parse(widget.periodo.desde);
  late DateTime _vista = DateTime(_ancla.year, _ancla.month);

  Periodo get _periodo => periodoDe(_ancla, _modo);

  @override
  Widget build(BuildContext context) {
    final periodo = _periodo;
    final dias = DateTime(_vista.year, _vista.month + 1, 0).day;
    final huecos = DateTime(_vista.year, _vista.month).weekday - 1;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            SegmentedButton<ModoPeriodo>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: ModoPeriodo.semana, label: Text('Semana')),
                ButtonSegment(
                  value: ModoPeriodo.quincena,
                  label: Text('Quincena'),
                ),
                ButtonSegment(value: ModoPeriodo.mes, label: Text('Mes')),
              ],
              selected: {_modo},
              onSelectionChanged: (v) => setState(() => _modo = v.first),
            ),
            Row(
              children: [
                IconButton(
                  tooltip: 'Mes anterior',
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => setState(
                    () => _vista = DateTime(_vista.year, _vista.month - 1),
                  ),
                ),
                Expanded(
                  child: Text(
                    '${nombreMes(_vista.month)} ${_vista.year}'.replaceRange(
                      0,
                      1,
                      nombreMes(_vista.month)[0].toUpperCase(),
                    ),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: 'Mes siguiente',
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => setState(
                    () => _vista = DateTime(_vista.year, _vista.month + 1),
                  ),
                ),
              ],
            ),
            Row(
              children: [
                for (final d in const ['L', 'M', 'M', 'J', 'V', 'S', 'D'])
                  Expanded(
                    child: Center(
                      child: Text(
                        d,
                        style: const TextStyle(color: apagadoSaldo),
                      ),
                    ),
                  ),
              ],
            ),
            GridView.count(
              crossAxisCount: 7,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.15,
              children: [
                for (var i = 0; i < huecos; i++) const SizedBox.shrink(),
                for (var dia = 1; dia <= dias; dia++)
                  _celda(DateTime(_vista.year, _vista.month, dia), periodo),
              ],
            ),
            Text(
              etiquetaPeriodo(periodo, _modo),
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(context, (modo: _modo, periodo: periodo)),
              child: const Text('Aplicar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _celda(DateTime dia, Periodo periodo) {
    final iso = fechaLocal(dia);
    final dentro =
        iso.compareTo(periodo.desde) >= 0 && iso.compareTo(periodo.hasta) <= 0;
    final extremo = iso == periodo.desde || iso == periodo.hasta;
    final hoy = iso == fechaLocal(DateTime.now());
    return InkWell(
      onTap: () => setState(() => _ancla = dia),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 2),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: extremo
              ? moradoSaldo
              : dentro
              ? const Color(0xFFECE2FF)
              : null,
          borderRadius: BorderRadius.circular(extremo ? 12 : 4),
          border: hoy && !extremo ? Border.all(color: moradoSaldo) : null,
        ),
        child: Text(
          '${dia.day}',
          style: TextStyle(
            color: extremo ? Colors.white : null,
            fontWeight: dentro ? FontWeight.w700 : null,
          ),
        ),
      ),
    );
  }
}
