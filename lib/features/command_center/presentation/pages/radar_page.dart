import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/shimmer_skeleton.dart';
import '../../../electoral_data/presentation/widgets/eleicao_contexto_chip.dart';
import '../../data/models/ia_models.dart';
import '../../domain/radar_logica.dart';
import '../providers/command_center_providers.dart';
import '../widgets/candidato_contexto_barra.dart';
import '../widgets/radar_tabela.dart';

/// Radar Territorial — porte de dados-eleitorais/radar (web): cruza votos
/// com a presença do gabinete (constituintes e demandas) por município.
class RadarPage extends ConsumerWidget {
  const RadarPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(temPermissaoProvider(Permissoes.eleitoralAnalise))) {
      return const SemPermissao(titulo: 'Radar Territorial');
    }
    final ctx = ref.watch(iaContextoProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Radar Territorial'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: Center(child: EleicaoContextoChip()),
          ),
        ],
      ),
      body: Column(
        children: [
          const CandidatoContextoBarra(),
          Expanded(
            child: ctx == null
                ? const AppEmptyState(
                    title: 'Selecione um candidato',
                    subtitle:
                        'Escolha um candidato para ver o radar territorial.',
                  )
                : const _Corpo(),
          ),
        ],
      ),
    );
  }
}

class _Corpo extends ConsumerWidget {
  const _Corpo();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(iaRadarProvider);
    return async.when(
      loading: () => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ShimmerSkeleton.card(height: 110),
          const SizedBox(height: 12),
          ShimmerSkeleton.card(height: 200),
        ],
      ),
      error: (e, _) => AppEmptyState(
        title: 'Erro ao carregar o radar',
        subtitle: e.toString(),
        actionLabel: 'Tentar novamente',
        onAction: () => ref.invalidate(iaRadarProvider),
      ),
      data: (radar) => RefreshIndicator(
        onRefresh: () async => ref.invalidate(iaRadarProvider),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            _Resumo(resumo: radar.resumo),
            _Lista(
              titulo: 'Alertas: votos sem presença do gabinete',
              cor: Colors.red.shade600,
              icone: Icons.warning_amber_rounded,
              itens: radarAlertasSemPresenca(radar.municipios),
              texto: (m) =>
                  '${m.nomeMunicipio}: ${m.votos} votos mas ZERO presença do gabinete',
              dica: 'Cadastre constituintes e atenda demandas neste município',
            ),
            _Lista(
              titulo: 'Oportunidades: presença sem votos expressivos',
              cor: Colors.green.shade700,
              icone: Icons.trending_up_rounded,
              itens: radar.oportunidades.take(6).toList(),
              texto: (m) =>
                  '${m.nomeMunicipio}: ${m.constituintes} constituinte(s) e ${m.demandas} demanda(s)',
              dica: 'Presença ativa com poucos votos registrados',
            ),
            RadarTabela(municipios: radar.municipios),
          ],
        ),
      ),
    );
  }
}

class _Resumo extends StatelessWidget {
  const _Resumo({required this.resumo});
  final IaRadarResumo resumo;

  @override
  Widget build(BuildContext context) {
    Widget card(String rot, int v, IconData i, Color c) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(i, size: 18, color: c),
            const SizedBox(height: 4),
            Text(
              '$v',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: c,
              ),
            ),
            Text(
              rot,
              maxLines: 2,
              style: const TextStyle(fontSize: 10.5, height: 1.2),
            ),
          ],
        ),
      ),
    );
    return Column(
      children: [
        Row(
          children: [
            card(
              'Municípios com votos',
              resumo.totalMunicipiosComVotos,
              Icons.place_outlined,
              Colors.blue.shade600,
            ),
            const SizedBox(width: 8),
            card(
              'Presença forte',
              resumo.comPresencaForte,
              Icons.trending_up_rounded,
              Colors.green.shade600,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            card(
              'Apenas votos (risco)',
              resumo.apenasVotos,
              Icons.warning_amber_rounded,
              Colors.red.shade600,
            ),
            const SizedBox(width: 8),
            card(
              'Sem presença',
              resumo.semPresenca,
              Icons.people_outline,
              Colors.grey.shade600,
            ),
          ],
        ),
      ],
    );
  }
}

class _Lista extends StatelessWidget {
  const _Lista({
    required this.titulo,
    required this.cor,
    required this.icone,
    required this.itens,
    required this.texto,
    required this.dica,
  });
  final String titulo;
  final Color cor;
  final IconData icone;
  final List<IaRadarMunicipio> itens;
  final String Function(IaRadarMunicipio) texto;
  final String dica;

  @override
  Widget build(BuildContext context) {
    if (itens.isEmpty) return const SizedBox.shrink();
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 8),
          child: Row(
            children: [
              Icon(icone, size: 18, color: cor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  titulo,
                  style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
        for (final m in itens)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cor.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(10),
              border: Border(left: BorderSide(color: cor, width: 4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  texto(m),
                  style: tt.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(dica, style: tt.labelSmall),
              ],
            ),
          ),
      ],
    );
  }
}
