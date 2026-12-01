import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../../../core/widgets/shimmer_skeleton.dart';
import '../../../dashboard/data/models/dashboard_stats_model.dart';
import '../../../dashboard/presentation/providers/dashboard_provider.dart';
import '../../../dashboard/presentation/providers/painel_provider.dart';
import '../../../dashboard/presentation/widgets/painel_completo.dart';
import '../../../ia_saude/presentation/providers/saude_ia_provider.dart';
import '../../../ia_saude/presentation/widgets/faixa_saude_ia.dart';
import '../widgets/acesso_rapido.dart';
import '../providers/arrasto_acesso_rapido_controller.dart';
import '../widgets/atendimentos_card.dart';
import '../widgets/dica_arrasto.dart';
import '../widgets/zona_remover.dart';
import '../widgets/modulos_inicio.dart';

/// Inicio: acoes rapidas, todos os modulos (como o menu web) e o painel.
class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});

  @override
  ConsumerState<DashboardPage> createState() => _EstadoDashboard();
}

class _EstadoDashboard extends ConsumerState<DashboardPage> {
  final _rolagem = ScrollController();
  late final ArrastoAcessoRapido _arrasto = ref.read(
    arrastoAcessoRapidoProvider,
  );

  @override
  void initState() {
    super.initState();
    _arrasto.rolagem = _rolagem;
  }

  @override
  void dispose() {
    _arrasto.cancelar();
    if (_arrasto.rolagem == _rolagem) _arrasto.rolagem = null;
    _rolagem.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Material proprio: durante a transicao para uma sub-pagina o HomePage
    // perde o Scaffold e o ListTile/InkWell do painel ficaria sem Material.
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        key: _arrasto.viewportKey,
        fit: StackFit.expand,
        children: [
          Positioned.fill(child: _conteudo()),
          const ZonaRemover(),
        ],
      ),
    );
  }

  Widget _conteudo() {
    final statsAsync = ref.watch(dashboardStatsProvider);
    // Com um cartao levantado o dedo so arrasta o cartao: a rolagem manual e
    // o puxar-para-atualizar ficam desligados ate soltar.
    return ListenableBuilder(
      listenable: _arrasto,
      builder: (context, filho) => RefreshIndicator(
        notificationPredicate: (n) => !_arrasto.ativo && n.depth == 0,
        onRefresh: () async {
          ref.read(dashboardRefreshProvider)();
          ref.invalidate(painelProvider);
          ref.read(saudeIaProvider.notifier).atualizar();
        },
        child: CustomScrollView(
          controller: _rolagem,
          physics: _arrasto.ativo
              ? const NeverScrollableScrollPhysics()
              : const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
          slivers: [filho!],
        ),
      ),
      child: _corpo(statsAsync),
    );
  }

  Widget _corpo(AsyncValue<DashboardStatsModel> statsAsync) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenH,
        AppSpacing.lg,
        AppSpacing.screenH,
        AppSpacing.xxl,
      ),
      sliver: SliverList(
        delegate: SliverChildListDelegate([
          const FaixaSaudeIa(),
          const AcessoRapido().animate().fadeIn(delay: 100.ms),
          const SizedBox(height: AppSpacing.lg),
          Text('MÓDULOS', style: AppTextStyles.eyebrow(context)),
          const SizedBox(height: AppSpacing.sm + 2),
          const DicaArrasto(),
          const ModulosInicio().animate().fadeIn(delay: 160.ms),
          const SizedBox(height: AppSpacing.lg),
          statsAsync.maybeWhen(
            data: (stats) => AtendimentosCard(
              recebidos: stats.atendimentosRecebidosHoje,
              atendidos: stats.atendimentosAtendidosHoje,
              aguardando: stats.atendimentosAguardando,
              arquivados: stats.atendimentosArquivadosHoje,
            ).animate().fadeIn(delay: 200.ms),
            orElse: () => ShimmerSkeleton.card(height: 110),
          ),
          const SizedBox(height: AppSpacing.lg),
          const PainelCompleto(),
        ]),
      ),
    );
  }
}
