import 'package:flutter/material.dart';

import '../../data/models/candidato_model.dart';
import '../../data/models/comparacao_model.dart';
import 'numero_formatado.dart';

class CandidatoSelector extends StatelessWidget {
  const CandidatoSelector({
    super.key,
    required this.label,
    required this.candidato,
    required this.onTap,
    required this.onClear,
  });

  final String label;
  final CandidatoModel? candidato;
  final VoidCallback onTap;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: candidato != null ? cs.primary : cs.outlineVariant,
          ),
        ),
        child: candidato == null
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add_circle_outline, color: cs.onSurfaceVariant),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                    textAlign: TextAlign.center,
                  ),
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          candidato!.nomeUrna,
                          style: tt.bodySmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      GestureDetector(
                        onTap: onClear,
                        child: Icon(
                          Icons.close,
                          size: 16,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '${candidato!.siglaPartido} · ${formatarVotos(candidato!.votosTotal)} votos',
                    style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
      ),
    );
  }
}

// ─── Barra comparativa horizontal (participação relativa) ────────────────────

class BarraComparativa extends StatelessWidget {
  const BarraComparativa({
    super.key,
    required this.votosA,
    required this.votosB,
    required this.nomeA,
    required this.nomeB,
    required this.corA,
    required this.corB,
  });

  final int votosA;
  final int votosB;
  final String nomeA;
  final String nomeB;
  final Color corA;
  final Color corB;

  @override
  Widget build(BuildContext context) {
    final total = votosA + votosB;
    final pctA = total > 0 ? (votosA * 100 / total) : 0.0;
    final pctB = total > 0 ? (votosB * 100 / total) : 0.0;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '${pctA.toStringAsFixed(1)}%',
                style: tt.labelSmall?.copyWith(
                  color: corA,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                'Participação entre os dois',
                style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
              ),
              const Spacer(),
              Text(
                '${pctB.toStringAsFixed(1)}%',
                style: tt.labelSmall?.copyWith(
                  color: corB,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 10,
              child: Row(
                children: [
                  if (pctA > 0)
                    Flexible(
                      flex: (pctA * 10).round().clamp(1, 10000),
                      child: Container(color: corA),
                    ),
                  if (pctB > 0)
                    Flexible(
                      flex: (pctB * 10).round().clamp(1, 10000),
                      child: Container(color: corB),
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

class StatsCardComparativo extends StatelessWidget {
  const StatsCardComparativo({
    super.key,
    required this.candidato,
    required this.color,
    required this.label,
  });

  final ComparacaoCandidatoModel candidato;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      color: cs.surface,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    candidato.siglaPartido.isNotEmpty
                        ? candidato.siglaPartido
                        : candidato.partido,
                    style: tt.labelSmall?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontSize: 10,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              candidato.nomeUrna,
              style: tt.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            Text(
              formatarNumero(candidato.stats.votosTotal),
              style: tt.headlineSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w900,
                height: 1.0,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'votos totais',
              style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(
                  Icons.location_on_outlined,
                  size: 12,
                  color: cs.onSurfaceVariant,
                ),
                const SizedBox(width: 3),
                Expanded(
                  child: Text(
                    '${candidato.stats.municipiosAtingidos} municípios',
                    style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                    overflow: TextOverflow.ellipsis,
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
