import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/formatacao/data_hora.dart';
import '../../data/models/destinacao_detalhe_modelos.dart';
import '../../domain/emendas_vocabulario.dart';
import 'emendas_comuns.dart';
import 'prazo_visual_chip.dart';

/// Prazos dos próximos 60 dias (de todas as emendas).
class PainelPrazosCard extends StatelessWidget {
  const PainelPrazosCard({super.key, required this.prazos});

  final List<PrazoEmenda> prazos;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return CartaoSecao(
      titulo: 'Próximos prazos',
      icone: Icons.event_outlined,
      subtitulo: 'Nos próximos 60 dias',
      child: prazos.isEmpty
          ? const VazioCartao('Nenhum prazo nos próximos 60 dias.')
          : Column(
              children: [
                for (final p in prazos)
                  InkWell(
                    // Prazo de destinação abre a destinação; o do envelope, a emenda.
                    onTap: () => context.push(
                      p.destinacaoId == null
                          ? '/home/emendas/emendas/${p.emendaId}'
                          : '/home/emendas/destinacoes/${p.destinacaoId}',
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          PrazoVisualChip(prazo: p),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.descricao,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: tt.bodyMedium,
                                ),
                                Text(
                                  '${rotulo(rotuloTipoPrazo, p.tipo)} · ${formatarData(p.data)}',
                                  style: tt.bodySmall?.copyWith(
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
