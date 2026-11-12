import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../data/models/coligacoes_hierarquia_model.dart';
import '../../domain/coligacoes_arvore_logica.dart';

final _fmt = NumberFormat.decimalPattern('pt_BR');

Color corStatus(String status) {
  switch (status) {
    case 'ELEITO':
      return Colors.green.shade700;
    case 'SUPLENTE':
      return Colors.orange.shade800;
    default:
      return Colors.grey.shade600;
  }
}

/// Linha de candidato da árvore: nº, nome de urna, partido, votos e status.
class ColigacaoCandidatoLinha extends StatelessWidget {
  const ColigacaoCandidatoLinha({super.key, required this.candidato});

  final CandidatoColigacao candidato;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final status = rotuloStatusCandidato(candidato);
    final cor = corStatus(status);
    return InkWell(
      onTap: candidato.sequencial.isEmpty
          ? null
          : () => context.push(
              '/home/eleitoral/candidato/${candidato.sequencial}',
            ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Row(
          children: [
            SizedBox(
              width: 44,
              child: Text(
                candidato.numero,
                style: tt.labelMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: cs.primary,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    candidato.nomeExibicao,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tt.labelLarge?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    candidato.siglaPartido,
                    style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _fmt.format(candidato.votos),
                  style: tt.labelMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                Container(
                  margin: const EdgeInsets.only(top: 2),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: cor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    status,
                    style: tt.labelSmall?.copyWith(
                      color: cor,
                      fontWeight: FontWeight.w800,
                      fontSize: 8.5,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
