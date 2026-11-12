import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/shimmer_skeleton.dart';
import '../../data/models/estatisticas_model.dart';
import '../../domain/partidos_logica.dart';
import '../providers/eleitoral_providers.dart';
import '../widgets/eleicao_contexto_chip.dart';
import '../widgets/filtros_extras_bar.dart';
import '../widgets/numero_formatado.dart';
import '../widgets/partido_detalhe_sheet.dart';

/// Lista de partidos da eleição — porte de dados-eleitorais/partidos (web):
/// busca por sigla, ordenação, taxa de eleição e detalhe do partido.
class PartidosPage extends ConsumerStatefulWidget {
  const PartidosPage({super.key});

  @override
  ConsumerState<PartidosPage> createState() => _PartidosPageState();
}

class _PartidosPageState extends ConsumerState<PartidosPage> {
  String _busca = '';
  OrdemPartido _ordem = OrdemPartido.votos;

  static const _rotulos = {
    OrdemPartido.votos: 'Votos',
    OrdemPartido.candidatos: 'Candidatos',
    OrdemPartido.eleitos: 'Eleitos',
    OrdemPartido.taxa: 'Taxa',
    OrdemPartido.sigla: 'Sigla',
  };

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(temPermissaoProvider(Permissoes.eleitoralPartidos))) {
      return const SemPermissao(titulo: 'Partidos');
    }
    final async = ref.watch(estatisticasPartidosProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Partidos'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: Center(child: EleicaoContextoChip()),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FiltrosExtrasBar(provider: filtrosExtrasAnaliseProvider),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Buscar partido pela sigla',
                prefixIcon: Icon(Icons.search),
                isDense: true,
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _busca = v),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                for (final o in OrdemPartido.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(_rotulos[o]!),
                      selected: _ordem == o,
                      onSelected: (_) => setState(() => _ordem = o),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: async.when(
              loading: () => ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  for (var i = 0; i < 6; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: ShimmerSkeleton.card(height: 72),
                    ),
                ],
              ),
              error: (e, _) => AppEmptyState(
                title: 'Erro ao carregar partidos',
                subtitle: e.toString(),
                actionLabel: 'Tentar novamente',
                onAction: () => ref.invalidate(estatisticasPartidosProvider),
              ),
              data: (stats) {
                final lista = filtrarOrdenarPartidos(
                  stats.partidosRanking,
                  busca: _busca,
                  ordem: _ordem,
                );
                if (lista.isEmpty) {
                  return const AppEmptyState(
                    title: 'Nenhum partido',
                    subtitle: 'Ajuste os filtros para ver os dados.',
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async =>
                      ref.invalidate(estatisticasPartidosProvider),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          stats.totalPartidos < stats.totalGeralPartidos
                              ? 'Mostrando ${lista.length} de ${stats.totalGeralPartidos} partidos'
                              : '${stats.totalGeralPartidos} partidos',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ),
                      for (final p in lista) _PartidoLinha(p: p),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _PartidoLinha extends StatelessWidget {
  const _PartidoLinha({required this.p});
  final PartidoRankingItem p;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final taxa = taxaEleicaoPartido(p);
    final cor = taxa >= 50
        ? Colors.green.shade700
        : taxa >= 30
        ? Colors.orange.shade800
        : Colors.red.shade700;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      color: cs.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => showPartidoDetalheSheet(context, p.sigla),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      p.sigla,
                      style: tt.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    desempenhoPartido(taxa),
                    style: tt.labelSmall?.copyWith(
                      color: cor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: cs.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${formatarNumero(p.candidatos)} candidatos · ${formatarNumero(p.eleitos)} eleitos · ${formatarNumero(p.votos)} votos',
                style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: (taxa / 100).clamp(0.0, 1.0),
                        minHeight: 6,
                        backgroundColor: cs.surfaceContainerHighest,
                        valueColor: AlwaysStoppedAnimation(cor),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('$taxa%', style: tt.labelSmall),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
