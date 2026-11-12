import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../../../core/widgets/shimmer_skeleton.dart';
import '../../domain/painel_modelos.dart';
import '../providers/painel_provider.dart';
import 'painel_cartao.dart';
import 'painel_graficos.dart';
import 'painel_indicadores.dart';
import 'painel_listas.dart';
import 'painel_seletor_periodo.dart';

/// Painel do Inicio em paridade com o Dashboard web (`data.panel`).
class PainelCompleto extends ConsumerWidget {
  const PainelCompleto({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(painelProvider);
    final painel = async.valueOrNull;
    void recarregar() => ref.invalidate(painelProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('PAINEL', style: AppTextStyles.eyebrow(context)),
        const SizedBox(height: AppSpacing.sm),
        const PainelSeletorPeriodo(),
        const SizedBox(height: AppSpacing.sm),
        if (async.isLoading && painel != null)
          const Padding(
            padding: EdgeInsets.only(bottom: 6),
            child: LinearProgressIndicator(minHeight: 2),
          ),
        if (painel == null && async.isLoading) ...[
          ShimmerSkeleton.card(height: 110),
          const SizedBox(height: AppSpacing.sm),
          ShimmerSkeleton.card(height: 180),
        ] else if (painel == null)
          PainelCartao(
            titulo: 'Painel',
            child: PainelBlocoErro(onRetry: recarregar),
          )
        else
          ..._blocos(context, ref, painel, recarregar),
      ],
    );
  }

  List<Widget> _blocos(
    BuildContext context,
    WidgetRef ref,
    PainelDashboard p,
    VoidCallback recarregar,
  ) {
    final w = p.widgets;
    final indicadoresErro = w.stats && p.stats == null;
    return [
      if (indicadoresErro)
        PainelCartao(
          titulo: 'Indicadores',
          child: PainelBlocoErro(onRetry: recarregar),
        )
      else
        PainelIndicadores(
          stats: w.stats ? p.stats : null,
          verba: w.stats && w.finances ? p.verba : null,
        ),
      blocoDoPainel<List<PainelBarra>>(
        titulo: 'Visão geral de atividades',
        liberado: w.recentActivities,
        bloco: p.graficoAtividades,
        onRetry: recarregar,
        construir: (b) => GraficoAtividades(barras: b),
      ),
      blocoDoPainel<List<PainelCategoria>>(
        titulo: 'Demandas por categoria',
        liberado: w.categories,
        bloco: p.categorias,
        onRetry: recarregar,
        construir: (b) => GraficoCategorias(categorias: b),
      ),
      blocoDoPainel<List<PainelDemanda>>(
        titulo: 'Demandas recentes',
        liberado: w.demands,
        bloco: p.demandasRecentes,
        onRetry: recarregar,
        construir: (b) => ListaDemandasRecentes(demandas: b),
      ),
      blocoDoPainel<List<PainelEvento>>(
        titulo: 'Agenda da semana',
        liberado: w.events,
        bloco: p.eventos,
        onRetry: recarregar,
        construir: (b) => ListaAgendaSemana(eventos: b),
      ),
      blocoDoPainel<List<PainelCidade>>(
        titulo: 'Distribuição geográfica',
        liberado: w.geographic,
        bloco: p.cidades,
        onRetry: recarregar,
        acao: _PaginadorGeografia(p.paginacaoCidades),
        construir: (b) => ListaGeografia(cidades: b),
      ),
      blocoDoPainel<List<PainelAtividade>>(
        titulo: 'Atividade recente',
        liberado: w.recentActivities,
        bloco: p.atividades,
        onRetry: recarregar,
        construir: (b) => FeedAtividades(atividades: b),
      ),
    ];
  }
}

class _PaginadorGeografia extends ConsumerWidget {
  const _PaginadorGeografia(this.pag);
  final PainelPaginacao pag;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (pag.totalPaginas <= 1) return const SizedBox.shrink();
    void ir(int pagina) =>
        ref.read(paginaGeograficaProvider.notifier).state = pagina;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Página anterior',
          visualDensity: VisualDensity.compact,
          onPressed: pag.temAnterior ? () => ir(pag.pagina - 1) : null,
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Text('${pag.pagina}/${pag.totalPaginas}'),
        IconButton(
          tooltip: 'Próxima página',
          visualDensity: VisualDensity.compact,
          onPressed: pag.temProxima ? () => ir(pag.pagina + 1) : null,
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ],
    );
  }
}
