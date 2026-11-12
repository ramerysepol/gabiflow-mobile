import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/models/coligacoes_hierarquia_model.dart';

final _fmt = NumberFormat.decimalPattern('pt_BR');

/// Os 8 cards de métricas do `resumo` da árvore.
class ColigacoesResumoCards extends StatelessWidget {
  const ColigacoesResumoCards({super.key, required this.resumo});

  final ResumoColigacoes resumo;

  @override
  Widget build(BuildContext context) {
    final itens = [
      ('Coligações', resumo.coligacoes, Icons.handshake_outlined),
      ('Federações', resumo.federacoes, Icons.hub_outlined),
      ('Partidos isolados', resumo.partidosIsolados, Icons.flag_outlined),
      ('Candidatos', resumo.candidatos, Icons.groups_outlined),
      ('Eleitos', resumo.eleitos, Icons.emoji_events_outlined),
      ('Votos nominais', resumo.votosNominais, Icons.how_to_vote_outlined),
      ('Votos de legenda', resumo.votosLegenda, Icons.label_outline),
      ('Total de votos', resumo.votos, Icons.functions_rounded),
    ];
    return LayoutBuilder(
      builder: (context, c) {
        final largura = (c.maxWidth - 8) / 2;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (rotulo, valor, icone) in itens)
              SizedBox(
                width: largura,
                child: _Card(rotulo: rotulo, valor: valor, icone: icone),
              ),
          ],
        );
      },
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.rotulo, required this.valor, required this.icone});

  final String rotulo;
  final int valor;
  final IconData icone;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icone, size: 20, color: cs.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _fmt.format(valor),
                  style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
                Text(
                  rotulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
