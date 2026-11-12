import 'package:flutter/material.dart';

import '../../domain/comparativo_logica.dart';
import 'numero_formatado.dart';

/// KPIs do placar para N candidatos: "Vence A", "Vence B", ... e "Empates".
class KpisPlacar extends StatelessWidget {
  const KpisPlacar({
    super.key,
    required this.placar,
    required this.empates,
    required this.cores,
  });

  final List<int> placar;
  final int empates;
  final List<Color> cores;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        for (var i = 0; i < placar.length; i++) ...[
          _Kpi(
            label: 'Vence ${rotuloCandidato(i)}',
            valor: placar[i],
            cor: cores[i],
          ),
          const SizedBox(width: 8),
        ],
        _Kpi(label: 'Empates', valor: empates, cor: cs.onSurfaceVariant),
      ],
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({required this.label, required this.valor, required this.cor});

  final String label;
  final int valor;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: cor.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: cor.withValues(alpha: 0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$valor',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: cor,
                  height: 1.0,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

/// Rodapé fixo: votos totais por candidato e placar de municípios vencidos.
class RodapeComparativo extends StatelessWidget {
  const RodapeComparativo({
    super.key,
    required this.totais,
    required this.placar,
    required this.empates,
    required this.cores,
    required this.qtdMunicipios,
  });

  final List<int> totais;
  final List<int> placar;
  final int empates;
  final List<Color> cores;
  final int qtdMunicipios;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Material(
      color: cs.surfaceContainer,
      elevation: 3,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Total · $qtdMunicipios municípios',
                style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: 2),
              Wrap(
                spacing: 14,
                runSpacing: 2,
                children: [
                  for (var i = 0; i < totais.length; i++)
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '${rotuloCandidato(i)} ',
                            style: TextStyle(
                              color: cores[i],
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                            ),
                          ),
                          TextSpan(
                            text: formatarNumero(totais[i]),
                            style: TextStyle(
                              color: cores[i],
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 10,
                children: [
                  Text(
                    'Municípios vencidos:',
                    style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  for (var i = 0; i < placar.length; i++)
                    Text(
                      '${rotuloCandidato(i)} ${placar[i]}',
                      style: tt.labelSmall?.copyWith(
                        color: cores[i],
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  Text(
                    'Empates: $empates',
                    style: tt.labelSmall?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
