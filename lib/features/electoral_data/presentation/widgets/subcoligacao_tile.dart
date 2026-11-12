import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/models/coligacoes_hierarquia_model.dart';
import '../../domain/coligacoes_arvore_logica.dart';
import 'coligacao_candidato_linha.dart';

final _fmt = NumberFormat.decimalPattern('pt_BR');

/// Federação ou partido isolado: candidatos, votos de legenda e PDF do bloco.
class SubcoligacaoTile extends StatelessWidget {
  const SubcoligacaoTile({
    super.key,
    required this.sub,
    required this.onPdfBloco,
  });

  final SubcoligacaoModel sub;
  final VoidCallback onPdfBloco;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final m = sub.metricas;
    final candidatos = ordenarCandidatos(sub.candidatos);
    final legenda = ordenarLegenda(sub.votosLegenda);

    return ExpansionTile(
      tilePadding: const EdgeInsets.symmetric(horizontal: 8),
      childrenPadding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      leading: Icon(
        sub.ehFederacao ? Icons.hub_outlined : Icons.flag_outlined,
        color: cs.primary,
      ),
      title: Row(
        children: [
          Flexible(
            child: Text(
              sub.nome,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          if (sub.ehFederacao) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: cs.tertiaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Federação',
                style: tt.labelSmall?.copyWith(
                  color: cs.onTertiaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
      subtitle: Text(
        '${m.candidatos} cand. · ${m.eleitos} eleitos · ${_fmt.format(m.votosTotal)} votos',
        style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
      ),
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: onPdfBloco,
            icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
            label: const Text('PDF deste bloco'),
          ),
        ),
        Row(
          children: [
            _Metrica('Nominais', _fmt.format(m.votosNominais)),
            _Metrica('Legenda', _fmt.format(m.votosLegenda)),
            _Metrica('Taxa eleição', '${m.taxaEleicao.toStringAsFixed(1)}%'),
          ],
        ),
        const Divider(height: 16),
        for (final c in candidatos) ColigacaoCandidatoLinha(candidato: c),
        if (legenda.isNotEmpty) ...[
          const Divider(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Votos de legenda',
              style: tt.labelMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          for (final l in legenda)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 4),
              child: Row(
                children: [
                  Expanded(child: Text(l.sigla, style: tt.labelMedium)),
                  Text(
                    _fmt.format(l.votos),
                    style: tt.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

class _Metrica extends StatelessWidget {
  const _Metrica(this.rotulo, this.valor);

  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        children: [
          Text(
            valor,
            style: tt.labelLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          Text(
            rotulo,
            style: tt.labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
