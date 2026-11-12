import 'package:flutter/material.dart';

import '../../../data/models/demanda_kpis_model.dart';

/// Grade 2x2 com os KPIs principais.
class PainelKpiCards extends StatelessWidget {
  const PainelKpiCards({super.key, required this.kpis});

  final DemandaKpis kpis;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tempo = kpis.tempoMedioDias;
    final itens = [
      ('Abertas', '${kpis.abertas}', Icons.inbox_rounded, cs.primary),
      ('Atrasadas', '${kpis.atrasadas}', Icons.warning_amber_rounded, cs.error),
      (
        'Concluídas no período',
        '${kpis.concluidasPeriodo}',
        Icons.check_circle_outline_rounded,
        const Color(0xFF059669),
      ),
      (
        'Tempo médio',
        tempo > 0 ? '${tempo.toStringAsFixed(1).replaceAll('.', ',')} d' : '—',
        Icons.timer_outlined,
        cs.tertiary,
      ),
    ];
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.7,
      children: [
        for (final (rotulo, valor, icone, cor) in itens)
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Icon(icone, size: 18, color: cor),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          rotulo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    valor,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: cor,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
