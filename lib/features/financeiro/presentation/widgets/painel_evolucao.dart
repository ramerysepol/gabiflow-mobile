import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/formatacao/competencia.dart';
import '../../../../core/formatacao/moeda.dart';
import '../../data/models/saldo_models.dart';
import 'fin_cores.dart';
import 'fin_estados.dart';

/// Evolucao dos ultimos 12 meses: barras empilhadas pago + previsto.
class PainelEvolucao extends StatelessWidget {
  const PainelEvolucao({
    super.key,
    required this.meses,
    required this.competencia,
  });
  final List<EvolucaoMes> meses;
  final String competencia;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final maior = meses.fold<double>(
      0,
      (m, e) => (e.gasto + e.previsto) > m ? e.gasto + e.previsto : m,
    );
    return FinCartao(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Evolução 12 meses',
            style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          Text(
            'Despesas pagas e previstas por mês',
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 10),
          if (meses.isEmpty || maior <= 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text('Sem lançamentos no período.', style: tt.bodySmall),
              ),
            )
          else
            SizedBox(
              height: 170,
              child: BarChart(
                BarChartData(
                  maxY: maior * 1.1,
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    leftTitles: const AxisTitles(),
                    rightTitles: const AxisTitles(),
                    topTitles: const AxisTitles(),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 22,
                        getTitlesWidget: (v, _) {
                          final i = v.toInt();
                          if (i < 0 || i >= meses.length)
                            return const SizedBox.shrink();
                          final c = meses[i].competencia;
                          final rot = rotuloCompetencia(c).split('/').first;
                          return Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              rot,
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: c == competencia
                                    ? FontWeight.w800
                                    : FontWeight.w400,
                                color: c == competencia
                                    ? cs.primary
                                    : cs.onSurfaceVariant,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipItem: (g, _, __, ___) {
                        final m = meses[g.x];
                        return BarTooltipItem(
                          '${rotuloCompetencia(m.competencia)}\n'
                          'Pago ${formatarMoeda(m.gasto)}\nPrevisto ${formatarMoeda(m.previsto)}',
                          const TextStyle(color: Colors.white, fontSize: 11),
                        );
                      },
                    ),
                  ),
                  barGroups: [
                    for (var i = 0; i < meses.length; i++)
                      BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: meses[i].gasto + meses[i].previsto,
                            width: 14,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4),
                            ),
                            rodStackItems: [
                              BarChartRodStackItem(0, meses[i].gasto, corOk),
                              BarChartRodStackItem(
                                meses[i].gasto,
                                meses[i].gasto + meses[i].previsto,
                                corAtencao.withValues(alpha: 0.7),
                              ),
                            ],
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 6),
          const Row(
            children: [
              _Legenda('Pago', corOk),
              SizedBox(width: 12),
              _Legenda('Previsto', corAtencao),
            ],
          ),
        ],
      ),
    );
  }
}

class _Legenda extends StatelessWidget {
  const _Legenda(this.rotulo, this.cor);
  final String rotulo;
  final Color cor;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: cor, shape: BoxShape.circle),
      ),
      const SizedBox(width: 4),
      Text(rotulo, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}
