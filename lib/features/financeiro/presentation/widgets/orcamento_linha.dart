import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/formatacao/moeda.dart';
import '../../data/models/orcamento_models.dart';
import '../../domain/orcamento_logica.dart';
import 'fin_chip.dart';
import 'fin_cores.dart';

String _texto(double v) =>
    v == 0 ? '' : v.toStringAsFixed(2).replaceAll('.', ',');

/// Linha do orcamento: rubrica, planejado (editavel), realizado e percentual.
class OrcamentoLinha extends StatefulWidget {
  const OrcamentoLinha({
    super.key,
    required this.linha,
    required this.planejado,
    required this.editavel,
    required this.onMudou,
  });

  final LinhaOrcamento linha;

  /// Planejado vigente (com a edicao aplicada) para calcular o percentual.
  final double planejado;
  final bool editavel;
  final ValueChanged<double> onMudou;

  @override
  State<OrcamentoLinha> createState() => _OrcamentoLinhaState();
}

class _OrcamentoLinhaState extends State<OrcamentoLinha> {
  late final _c = TextEditingController(text: _texto(widget.planejado));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final l = widget.linha;
    final pct = percentualOrcamento(l.realizado, widget.planejado);
    final nivel = nivelOrcamento(pct);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(l.rubricaNome, style: tt.titleSmall)),
              if (widget.planejado > 0)
                FinChip('${pct.round()}%', corAlerta(nivel), ponto: true),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: widget.editavel
                    ? TextField(
                        controller: _c,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Planejado',
                          prefixText: 'R\$ ',
                          isDense: true,
                        ),
                        onChanged: (v) => widget.onMudou(lerValorDigitado(v)),
                      )
                    : _Valor('Planejado', formatarMoeda(l.planejado)),
              ),
              const SizedBox(width: 12),
              Expanded(child: _Valor('Realizado', formatarMoeda(l.realizado))),
            ],
          ),
          Divider(height: 16, color: cs.outlineVariant),
        ],
      ),
    );
  }
}

class _Valor extends StatelessWidget {
  const _Valor(this.rotulo, this.valor);
  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(rotulo, style: tt.labelSmall),
        Text(
          valor,
          style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
