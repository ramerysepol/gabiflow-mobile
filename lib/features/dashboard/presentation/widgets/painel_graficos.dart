import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../domain/painel_modelos.dart';
import 'painel_cartao.dart';

/// Mesma paleta do painel web.
const coresPainel = <Color>[
  Color(0xFF3B82F6),
  Color(0xFF10B981),
  Color(0xFFF59E0B),
  Color(0xFF8B5CF6),
  Color(0xFFF43F5E),
  Color(0xFF06B6D4),
];

/// "Visão geral de atividades": barras por categoria (`activityChart`),
/// como o grafico da web.
class GraficoAtividades extends StatelessWidget {
  const GraficoAtividades({super.key, required this.barras});
  final List<PainelBarra> barras;

  @override
  Widget build(BuildContext context) {
    if (barras.isEmpty) {
      return const PainelVazio('Nenhuma atividade no período');
    }
    final maximo = barras
        .map((b) => b.quantidade)
        .reduce((a, b) => a > b ? a : b);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 16, 12),
      child: Column(
        children: [
          SizedBox(
            height: 150,
            child: BarChart(
              BarChartData(
                maxY: (maximo * 1.2).ceilToDouble().clamp(1, double.infinity),
                gridData: const FlGridData(drawVerticalLine: false),
                borderData: FlBorderData(show: false),
                barTouchData: BarTouchData(enabled: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  bottomTitles: const AxisTitles(),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      interval: maximo <= 4 ? 1 : null,
                      getTitlesWidget: (v, meta) => v == meta.max
                          ? const SizedBox.shrink()
                          : Text(
                              v.toInt().toString(),
                              style: const TextStyle(fontSize: 10),
                            ),
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < barras.length; i++)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: barras[i].quantidade.toDouble(),
                          color: coresPainel[i % coresPainel.length],
                          width: 22,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              for (var i = 0; i < barras.length; i++)
                LegendaPainel(
                  cor: coresPainel[i % coresPainel.length],
                  texto: '${barras[i].rotulo} (${barras[i].quantidade})',
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Rosca de demandas por categoria.
class GraficoCategorias extends StatelessWidget {
  const GraficoCategorias({super.key, required this.categorias});
  final List<PainelCategoria> categorias;

  @override
  Widget build(BuildContext context) {
    if (categorias.isEmpty) {
      return const PainelVazio('Nenhuma categoria encontrada');
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            height: 120,
            child: PieChart(
              PieChartData(
                centerSpaceRadius: 32,
                sectionsSpace: 2,
                sections: [
                  for (var i = 0; i < categorias.length; i++)
                    PieChartSectionData(
                      value: categorias[i].quantidade.toDouble(),
                      color: coresPainel[i % coresPainel.length],
                      showTitle: false,
                      radius: 22,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < categorias.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: LegendaPainel(
                      cor: coresPainel[i % coresPainel.length],
                      texto:
                          '${categorias[i].nome}: ${categorias[i].quantidade} '
                          '(${categorias[i].percentual.toStringAsFixed(0)}%)',
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class LegendaPainel extends StatelessWidget {
  const LegendaPainel({super.key, required this.cor, required this.texto});
  final Color cor;
  final String texto;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 9,
        height: 9,
        decoration: BoxDecoration(color: cor, shape: BoxShape.circle),
      ),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          texto,
          style: const TextStyle(fontSize: 11.5),
          overflow: TextOverflow.ellipsis,
        ),
      ),
    ],
  );
}
