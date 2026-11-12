import 'package:flutter/material.dart';

import '../../../../core/formatacao/moeda.dart';
import '../../domain/semaforo.dart';
import 'fin_cores.dart';

/// Barra gasto / previsto sobre o valor (verba ou rubrica). O gasto usa a cor
/// do semaforo; o previsto aparece em ambar translucido atras.
class BarraSaldo extends StatelessWidget {
  const BarraSaldo({
    super.key,
    required this.valor,
    required this.gasto,
    required this.previsto,
    this.alerta = 'ok',
    this.altura = 10,
    this.legenda = false,
  });

  final double? valor;
  final double gasto;
  final double previsto;
  final String alerta;
  final double altura;
  final bool legenda;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final base = baseDaBarra(valor, gasto, previsto);
    final cor = corAlerta(alerta);
    final saldo = (valor ?? 0) - gasto - previsto;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          label:
              'Gasto ${formatarMoeda(gasto)}, previsto ${formatarMoeda(previsto)}'
              '${(valor ?? 0) > 0 ? ', de ${formatarMoeda(valor)}' : ''}',
          child: ClipRRect(
            borderRadius: BorderRadius.circular(altura),
            child: SizedBox(
              height: altura,
              child: LayoutBuilder(
                builder: (_, c) => Stack(
                  children: [
                    Container(color: cs.surfaceContainerHighest),
                    Container(
                      width: c.maxWidth * fracaoBarra(gasto + previsto, base),
                      color: corAtencao.withValues(alpha: 0.5),
                    ),
                    Container(
                      width: c.maxWidth * fracaoBarra(gasto, base),
                      color: cor,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (legenda) ...[
          const SizedBox(height: 6),
          Wrap(
            spacing: 12,
            runSpacing: 2,
            children: [
              _Item('Gasto', formatarMoedaCompacta(gasto), cor),
              _Item('Previsto', formatarMoedaCompacta(previsto), corAtencao),
              if ((valor ?? 0) > 0)
                _Item(
                  'Saldo',
                  formatarMoedaCompacta(saldo),
                  saldo < 0 ? corEstouro : cs.outline,
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _Item extends StatelessWidget {
  const _Item(this.rotulo, this.valor, this.cor);
  final String rotulo;
  final String valor;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: cor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text('$rotulo ', style: tt.bodySmall),
        Text(valor, style: tt.bodySmall?.copyWith(fontWeight: FontWeight.w700)),
      ],
    );
  }
}
