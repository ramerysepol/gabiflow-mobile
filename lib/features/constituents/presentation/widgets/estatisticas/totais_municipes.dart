import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/theme/design_tokens.dart';
import '../../../domain/mapa_calculo.dart';
import '../../../domain/nivel_apoio.dart';
import '../../providers/ferramentas_provider.dart';

String _milhar(int n) =>
    n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');

class _Cartao extends StatelessWidget {
  const _Cartao(this.icone, this.rotulo, this.valor);
  final IconData icone;
  final String rotulo;
  final AsyncValue<int> valor;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icone, color: cs.primary),
              const SizedBox(height: AppSpacing.xs),
              Text(
                valor.when(
                  data: _milhar,
                  loading: () => '...',
                  error: (_, __) => '—',
                ),
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              Text(rotulo, style: Theme.of(context).textTheme.labelMedium),
            ],
          ),
        ),
      ),
    );
  }
}

/// Total de munícipes e de voluntários (como os cartões da aba da web).
class TotaisMunicipes extends ConsumerWidget {
  const TotaisMunicipes({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        _Cartao(
          Icons.people_alt_rounded,
          'Munícipes',
          ref.watch(
            contagemMunicipesProvider((nivel: null, voluntarios: false)),
          ),
        ),
        _Cartao(
          Icons.volunteer_activism_rounded,
          'Voluntários',
          ref.watch(
            contagemMunicipesProvider((nivel: null, voluntarios: true)),
          ),
        ),
      ],
    );
  }
}

/// Distribuição por nível de apoio (contagens da lista por `supportLevel`).
class DistribuicaoApoio extends ConsumerWidget {
  const DistribuicaoApoio({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final total = ref.watch(
      contagemMunicipesProvider((nivel: null, voluntarios: false)),
    );
    final contagens = [
      for (final n in niveisApoioWeb)
        (
          n,
          ref.watch(
            contagemMunicipesProvider((nivel: n.valor, voluntarios: false)),
          ),
        ),
    ];
    final prontos = total.hasValue && contagens.every((c) => c.$2.hasValue);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Nível de apoio', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        if (!prontos)
          const LinearProgressIndicator()
        else
          _Pizza(
            total: total.value!,
            fatias: [
              for (final c in contagens)
                (c.$1.rotulo, c.$2.value!, corArgbDoNivel(c.$1.valor)),
            ],
          ),
      ],
    );
  }
}

class _Pizza extends StatelessWidget {
  const _Pizza({required this.total, required this.fatias});
  final int total;
  final List<(String, int, int)> fatias;

  @override
  Widget build(BuildContext context) {
    final somados = fatias.fold<int>(0, (a, f) => a + f.$2);
    final outros = (total - somados).clamp(0, total);
    final todas = [
      ...fatias,
      if (outros > 0) ('Sem nível / neutro', outros, 0xFF9E9E9E),
    ].where((f) => f.$2 > 0).toList();
    if (todas.isEmpty) return const Text('Sem dados.');
    return Row(
      children: [
        SizedBox(
          width: 130,
          height: 130,
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 28,
              sections: [
                for (final f in todas)
                  PieChartSectionData(
                    value: f.$2.toDouble(),
                    color: Color(f.$3),
                    showTitle: false,
                    radius: 28,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            children: [
              for (final f in todas)
                Row(
                  children: [
                    Icon(Icons.circle, size: 12, color: Color(f.$3)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(f.$1, style: const TextStyle(fontSize: 12)),
                    ),
                    Text(
                      _milhar(f.$2),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}
