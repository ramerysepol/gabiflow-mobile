// Grafico de barras agrupadas por dia (duas series) com fl_chart.
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../data/models/estatisticas_models.dart';
import '../../domain/formatacao_gestao.dart';

class GraficoBarrasDuplas extends StatelessWidget {
  const GraficoBarrasDuplas({
    super.key,
    required this.pontos,
    required this.rotuloA,
    required this.rotuloB,
    this.corA,
    this.corB,
  });
  final List<PontoDia> pontos;
  final String rotuloA;
  final String rotuloB;
  final Color? corA;
  final Color? corB;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final a = corA ?? cs.primary;
    final b = corB ?? const Color(0xFF16A34A);
    final maxY = pontos.fold<int>(
      1,
      (m, p) => [m, p.a, p.b].reduce((x, y) => x > y ? x : y),
    );
    // Barras finas: limita aos ultimos 31 dias para caber no celular.
    final dados = pontos.length > 31
        ? pontos.sublist(pontos.length - 31)
        : pontos;
    final passo = (dados.length / 6).ceil().clamp(1, 99);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 180,
          child: BarChart(
            BarChartData(
              maxY: maxY * 1.15,
              gridData: const FlGridData(drawVerticalLine: false),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(),
                rightTitles: const AxisTitles(),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 32,
                    getTitlesWidget: (v, meta) => v == meta.max
                        ? const SizedBox.shrink()
                        : Text(
                            inteiroPtBr(v),
                            style: const TextStyle(fontSize: 10),
                          ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 22,
                    getTitlesWidget: (v, _) {
                      final i = v.toInt();
                      if (i < 0 || i >= dados.length || i % passo != 0) {
                        return const SizedBox.shrink();
                      }
                      return Text(
                        diaMes(dados[i].data),
                        style: const TextStyle(fontSize: 10),
                      );
                    },
                  ),
                ),
              ),
              barGroups: [
                for (var i = 0; i < dados.length; i++)
                  BarChartGroupData(
                    x: i,
                    barsSpace: 1,
                    barRods: [
                      BarChartRodData(
                        toY: dados[i].a.toDouble(),
                        width: 4,
                        color: a,
                      ),
                      BarChartRodData(
                        toY: dados[i].b.toDouble(),
                        width: 4,
                        color: b,
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 16,
          children: [
            _Legenda(cor: a, texto: rotuloA),
            _Legenda(cor: b, texto: rotuloB),
          ],
        ),
      ],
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
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: cor,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: 6),
      Text(texto, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}

/// Mapa de calor das 24 horas (intensidade proporcional ao pico).
class MapaCalorHoras extends StatelessWidget {
  const MapaCalorHoras({super.key, required this.horas});
  final List<int> horas;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final pico = horas.fold<int>(1, (m, v) => v > m ? v : m);
    return GridView.count(
      crossAxisCount: 8,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 4,
      crossAxisSpacing: 4,
      childAspectRatio: 1.5,
      children: [
        for (var h = 0; h < 24; h++)
          Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: cs.primary.withValues(
                alpha: (horas[h] / pico).clamp(0.06, 1.0),
              ),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '${h}h',
              style: TextStyle(
                fontSize: 10,
                color: horas[h] / pico > 0.5 ? cs.onPrimary : cs.onSurface,
              ),
            ),
          ),
      ],
    );
  }
}
