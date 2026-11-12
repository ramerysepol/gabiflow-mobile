import 'package:flutter/material.dart';

import '../../../../core/formatacao/moeda.dart';
import '../../data/models/envelope_modelos.dart';
import '../../domain/envelope_logica.dart';
import 'emendas_comuns.dart';

/// Totais do filtro inteiro (todas as páginas): barra de execução e saldo.
class EmendasTotaisCard extends StatelessWidget {
  const EmendasTotaisCard({super.key, required this.totais});
  final TotaisFiltroEmendas totais;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t = totais.totais;
    return CartaoSecao(
      titulo: 'Total do filtro: ${formatarMoedaCompacta(totais.valorTotal)}',
      icone: Icons.summarize_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BarraExecucao(
            total: totais.valorTotal,
            segmentos: segmentosEnvelope(t),
          ),
          Text(
            'Saldo sem destinação: ${formatarMoeda(t.saldo)}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: saldoNegativo(t) ? cs.error : cs.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
