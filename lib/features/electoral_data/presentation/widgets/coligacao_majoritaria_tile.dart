import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/models/coligacoes_hierarquia_model.dart';
import 'subcoligacao_tile.dart';

final _fmt = NumberFormat.decimalPattern('pt_BR');

/// Nível 1 da árvore: coligação majoritária e suas federações/partidos.
class ColigacaoMajoritariaTile extends StatelessWidget {
  const ColigacaoMajoritariaTile({
    super.key,
    required this.coligacao,
    required this.onPdfBloco,
    this.iniciaAberta = false,
  });

  final ColigacaoMajoritariaModel coligacao;
  final ValueChanged<SubcoligacaoModel> onPdfBloco;
  final bool iniciaAberta;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      color: cs.surfaceContainerHighest.withValues(alpha: 0.35),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.6)),
      ),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        initiallyExpanded: iniciaAberta,
        shape: const Border(),
        collapsedShape: const Border(),
        leading: Icon(
          coligacao.ehOutros
              ? Icons.more_horiz_rounded
              : Icons.handshake_outlined,
          color: cs.primary,
        ),
        title: Text(
          coligacao.nome,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(
          '${coligacao.subcoligacoes.length} bloco(s) · ${coligacao.candidatos} cand. · '
          '${coligacao.eleitos} eleitos · ${_fmt.format(coligacao.votos)} votos',
          style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        children: [
          if ((coligacao.composicao ?? '').isNotEmpty && !coligacao.ehOutros)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  coligacao.composicao!,
                  style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ),
            ),
          for (final s in coligacao.subcoligacoes)
            SubcoligacaoTile(sub: s, onPdfBloco: () => onPdfBloco(s)),
        ],
      ),
    );
  }
}
