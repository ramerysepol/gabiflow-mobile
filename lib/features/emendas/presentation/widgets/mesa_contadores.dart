import 'package:flutter/material.dart';

import '../../../../core/formatacao/moeda.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../data/models/destinacao_modelos.dart';
import '../../domain/emendas_vocabulario.dart';

/// Contadores por status; tocar alterna o filtro de status.
class MesaContadores extends StatelessWidget {
  const MesaContadores({
    super.key,
    required this.contadores,
    required this.ativos,
    required this.aoAlternar,
    required this.carregando,
  });

  final ContadoresDestinacoes contadores;
  final List<String> ativos;
  final ValueChanged<String> aoAlternar;
  final bool carregando;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      height: 76,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenH),
        itemCount: statusKanban.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final s = statusKanban[i];
          final ativo = ativos.contains(s);
          final cor = Color(corDoStatus(s));
          return InkWell(
            borderRadius: BorderRadius.circular(AppRadius.control),
            onTap: () => aoAlternar(s),
            child: Container(
              width: 118,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: ativo ? cor.withValues(alpha: 0.12) : cs.surface,
                borderRadius: BorderRadius.circular(AppRadius.control),
                border: Border.all(
                  color: ativo ? cor : cs.outlineVariant,
                  width: ativo ? 1.5 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: cor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          rotulo(rotuloStatusDestinacao, s),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: tt.labelSmall,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    carregando ? '…' : '${contadores.porStatus[s] ?? 0}',
                    style: tt.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    formatarMoedaCompacta(contadores.valorPorStatus[s] ?? 0),
                    style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
