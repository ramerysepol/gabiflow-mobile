import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../data/models/metricas_v2_models.dart';
import '../../domain/supervisor_logica.dart';
import 'supervisor_cores.dart';

/// Distribuicao de sentimento das conversas aguardando/ativas (rosca + lista).
class SecaoSentimento extends StatelessWidget {
  const SecaoSentimento({super.key, required this.m, required this.aoFiltrar});
  final MetricasV2 m;
  final void Function(String sentimento) aoFiltrar;

  @override
  Widget build(BuildContext context) {
    final total = sentimentosOrdem.fold(
      0,
      (a, s) => a + m.contagemSentimento(s),
    );
    return Column(
      children: [
        if (total > 0)
          SizedBox(
            height: 150,
            child: PieChart(
              PieChartData(
                centerSpaceRadius: 42,
                sectionsSpace: 2,
                sections: [
                  for (final s in sentimentosOrdem)
                    if (m.contagemSentimento(s) > 0)
                      PieChartSectionData(
                        value: m.contagemSentimento(s).toDouble(),
                        color: corDoTom(context, tomSentimento(s)),
                        radius: 26,
                        showTitle: false,
                      ),
                ],
              ),
            ),
          )
        else
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text('Sem conversas em andamento para classificar.'),
          ),
        for (final s in sentimentosOrdem)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            onTap: m.contagemSentimento(s) == 0 ? null : () => aoFiltrar(s),
            leading: CircleAvatar(
              radius: 6,
              backgroundColor: corDoTom(context, tomSentimento(s)),
            ),
            title: Text(rotuloSentimento(s)),
            trailing: Text(
              '${m.contagemSentimento(s)}',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
      ],
    );
  }
}
