import 'package:flutter/material.dart';

import '../../../../core/formatacao/moeda.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../data/models/envelope_modelos.dart';
import '../../domain/envelope_logica.dart';
import 'cartao_emenda.dart';
import 'emendas_comuns.dart';

/// Cabeçalho do envelope: título, chips, valor, saldo e barra de execução.
class EmendaCabecalho extends StatelessWidget {
  const EmendaCabecalho({super.key, required this.e});
  final EmendaResumo e;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(AppRadius.cardLarge),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(e.titulo, style: tt.titleMedium),
          const SizedBox(height: 6),
          ChipsEmenda(e),
          const SizedBox(height: 4),
          Text(
            '${e.ano}${e.numeroOficial != null ? ' · nº ${e.numeroOficial}' : ''}',
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 10),
          Text(formatarMoeda(e.valorTotal), style: tt.headlineSmall),
          Text(
            'Saldo sem destinação: ${formatarMoedaCompacta(e.totais.saldo)}',
            style: tt.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: saldoNegativo(e.totais) ? cs.error : cs.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          BarraExecucao(
            total: e.valorTotal,
            segmentos: segmentosEnvelope(e.totais),
          ),
        ],
      ),
    );
  }
}
