import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/proposicao_model.dart';
import '../../domain/formatos.dart';
import '../../domain/rotas_legislativo.dart';
import 'chips_legislativo.dart';

class ProposicaoCard extends StatelessWidget {
  const ProposicaoCard({super.key, required this.proposicao});
  final Proposicao proposicao;

  @override
  Widget build(BuildContext context) {
    final p = proposicao;
    final cs = Theme.of(context).colorScheme;
    final pequeno = Theme.of(
      context,
    ).textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push(rotaProposicao(p.id)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      p.identificacao,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                resumirTexto(p.ementa, 200),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  ChipSituacao(p.situacaoGrupo),
                  ChipRelacao(p.relacao),
                  ChipOrigem(p.origem),
                  if (p.pendenteVinculo) const ChipPendenteVinculo(),
                  if (p.naPauta) const ChipNaPauta(),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${p.orgaoAtual != null ? '${p.orgaoAtual} · ' : ''}'
                '${p.ultimaTramitacaoEm != null ? 'tramitou ${tempoRelativo(p.ultimaTramitacaoEm)}' : 'apresentada em ${dataLegivel(p.dataApresentacao)}'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: pequeno,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
