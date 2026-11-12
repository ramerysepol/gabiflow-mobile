import 'package:flutter/material.dart';

import '../../../../core/formatacao/data_hora.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../data/models/ideia.dart';
import '../../domain/ideia_vocabulario.dart';
import 'ideias_comuns.dart';

/// Cartão da lista de Ideias e do pipeline de Proposições.
class CartaoIdeia extends StatelessWidget {
  const CartaoIdeia({
    super.key,
    required this.ideia,
    required this.aoTocar,
    this.rodape,
  });
  final Ideia ideia;
  final VoidCallback aoTocar;
  final Widget? rodape;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: aoTocar,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ChipStatusIdeia(ideia.status),
                  Pilula(rotuloDaEsfera(ideia.esfera), const Color(0xFF64748B)),
                  if (ideia.tipoProposicao != null && ideia.seloRisco != null)
                    Pilula(ideia.tipoProposicao!, AppColors.infoLight),
                  if (ideia.seloRisco != null) SeloRiscoChip(ideia.seloRisco!),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                ideia.titulo,
                style: tt.titleSmall,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              if (ideia.descricao != null) ...[
                const SizedBox(height: 4),
                Text(
                  ideia.descricao!,
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.thumb_up_alt_outlined,
                    size: 14,
                    color: cs.onSurfaceVariant,
                  ),
                  const SizedBox(width: 3),
                  Text('${ideia.votosPositivos}', style: tt.labelSmall),
                  const SizedBox(width: 10),
                  Icon(
                    Icons.thumb_down_alt_outlined,
                    size: 14,
                    color: cs.onSurfaceVariant,
                  ),
                  const SizedBox(width: 3),
                  Text('${ideia.votosNegativos}', style: tt.labelSmall),
                  const Spacer(),
                  if (ideia.tema != null)
                    Flexible(
                      child: Text(
                        ideia.tema!,
                        style: tt.labelSmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  if (ideia.criadoEm != null) ...[
                    const SizedBox(width: 8),
                    Text(
                      formatarData(ideia.criadoEm),
                      style: tt.labelSmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
              if (rodape != null) ...[const SizedBox(height: 10), rodape!],
            ],
          ),
        ),
      ),
    );
  }
}
