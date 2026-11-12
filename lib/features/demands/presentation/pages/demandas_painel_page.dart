import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/friendly_error.dart';
import '../../data/models/demanda_kpis_model.dart';
import '../providers/demanda_painel_providers.dart';
import '../widgets/painel/painel_atrasadas_lista.dart';
import '../widgets/painel/painel_bairros_lista.dart';
import '../widgets/painel/painel_evolucao_chart.dart';
import '../widgets/painel/painel_kpi_cards.dart';

/// Painel gerencial de demandas (KPIs, atrasos e evolução).
class DemandasPainelPage extends ConsumerStatefulWidget {
  const DemandasPainelPage({super.key});

  @override
  ConsumerState<DemandasPainelPage> createState() => _DemandasPainelPageState();
}

class _DemandasPainelPageState extends ConsumerState<DemandasPainelPage> {
  PeriodoKpis _periodo = PeriodoKpis.d30;
  String? _area;

  @override
  Widget build(BuildContext context) {
    final params = (periodo: _periodo, area: _area);
    final async = ref.watch(painelKpisProvider(params));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Painel de demandas'),
        actions: [
          IconButton(
            tooltip: 'Kanban',
            icon: const Icon(Icons.view_kanban_outlined),
            onPressed: () => context.push('/home/demands/kanban'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(painelKpisProvider(params));
          await ref
              .read(painelKpisProvider(params).future)
              .catchError((_) => const DemandaKpis());
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final p in PeriodoKpis.values)
                  ChoiceChip(
                    label: Text(p.rotulo),
                    selected: _periodo == p,
                    onSelected: (_) => setState(() => _periodo = p),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              children: [
                for (final (v, r) in [
                  (null, 'Todas as áreas'),
                  ('geral', 'Geral'),
                  ('saude', 'Saúde'),
                ])
                  ChoiceChip(
                    label: Text(r),
                    selected: _area == v,
                    onSelected: (_) => setState(() => _area = v),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            ...async.when(
              loading: () => const [
                Padding(
                  padding: EdgeInsets.all(48),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
              error: (e, _) => [
                Text(mensagemAmigavel(e)),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: () => ref.invalidate(painelKpisProvider(params)),
                  child: const Text('Tentar de novo'),
                ),
              ],
              data: (k) => [
                PainelKpiCards(kpis: k),
                const SizedBox(height: 14),
                PainelAtrasadasLista(
                  titulo: 'Atrasadas por responsável',
                  grupos: k.porResponsavel,
                ),
                const SizedBox(height: 14),
                PainelAtrasadasLista(
                  titulo: 'Atrasadas por órgão',
                  grupos: k.porOrgao,
                ),
                const SizedBox(height: 14),
                PainelEvolucaoChart(semanas: k.evolucao),
                const SizedBox(height: 14),
                PainelBairrosLista(bairros: k.porBairro),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
