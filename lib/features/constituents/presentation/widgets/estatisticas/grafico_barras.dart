import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../domain/estatisticas_local.dart';

/// Barras verticais com a quantidade por item (nomes abreviados no eixo).
class GraficoBarras extends StatelessWidget {
  const GraficoBarras({super.key, required this.itens});

  final List<ItemEstatistica> itens;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final maximo = itens.fold<int>(
      0,
      (a, i) => i.quantidade > a ? i.quantidade : a,
    );
    return SizedBox(
      height: 190,
      child: BarChart(
        BarChartData(
          maxY: maximo == 0 ? 1 : maximo * 1.15,
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            topTitles: const AxisTitles(),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                getTitlesWidget: (v, _) {
                  final i = v.toInt();
                  if (i < 0 || i >= itens.length) return const SizedBox();
                  final nome = itens[i].rotulo;
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      nome.length > 6 ? '${nome.substring(0, 5)}.' : nome,
                      style: const TextStyle(fontSize: 10),
                    ),
                  );
                },
              ),
            ),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (g, _, rod, __) => BarTooltipItem(
                '${itens[g.x].rotulo}\n${rod.toY.toInt()}',
                const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < itens.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: itens[i].quantidade.toDouble(),
                    color: cs.primary,
                    width: 16,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
