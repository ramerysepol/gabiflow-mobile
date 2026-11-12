import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../data/models/demanda_kpis_model.dart';

/// Evolução semanal: criadas x concluídas (linhas).
class PainelEvolucaoChart extends StatelessWidget {
  const PainelEvolucaoChart({super.key, required this.semanas});

  final List<KpiSemana> semanas;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    const verde = Color(0xFF059669);

    LineChartBarData linha(Color cor, int Function(KpiSemana) v) =>
        LineChartBarData(
          spots: [
            for (var i = 0; i < semanas.length; i++)
              FlSpot(i.toDouble(), v(semanas[i]).toDouble()),
          ],
          color: cor,
          isCurved: true,
          barWidth: 3,
          dotData: FlDotData(show: semanas.length <= 14),
        );

    final passo = (semanas.length / 5).ceil().clamp(1, 100);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Evolução semanal',
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _Legenda(cor: cs.primary, texto: 'Criadas'),
                const SizedBox(width: 16),
                const _Legenda(cor: verde, texto: 'Concluídas'),
              ],
            ),
            const SizedBox(height: 12),
            if (semanas.length < 2)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'Dados insuficientes para o gráfico.',
                    style: TextStyle(color: cs.onSurfaceVariant),
                  ),
                ),
              )
            else
              SizedBox(
                height: 200,
                child: LineChart(
                  LineChartData(
                    minY: 0,
                    gridData: FlGridData(
                      drawVerticalLine: false,
                      getDrawingHorizontalLine: (_) => FlLine(
                        color: cs.outlineVariant.withValues(alpha: 0.5),
                        strokeWidth: 1,
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(),
                      rightTitles: const AxisTitles(),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 28,
                          getTitlesWidget: (v, m) => v == m.max || v == m.min
                              ? const SizedBox.shrink()
                              : Text(
                                  v.toInt().toString(),
                                  style: const TextStyle(fontSize: 10),
                                ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          interval: passo.toDouble(),
                          getTitlesWidget: (v, _) {
                            final i = v.toInt();
                            if (i < 0 || i >= semanas.length) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                semanas[i].rotulo,
                                style: const TextStyle(fontSize: 10),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    lineBarsData: [
                      linha(cs.primary, (s) => s.criadas),
                      linha(verde, (s) => s.concluidas),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Legenda extends StatelessWidget {
  const _Legenda({required this.cor, required this.texto});

  final Color cor;
  final String texto;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(width: 12, height: 4, color: cor),
      const SizedBox(width: 6),
      Text(texto, style: Theme.of(context).textTheme.labelSmall),
    ],
  );
}
