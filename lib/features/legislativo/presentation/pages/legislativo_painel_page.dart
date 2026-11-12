import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../data/datasources/legislativo_http.dart';
import '../../data/models/alerta_painel_model.dart';
import '../../domain/rotas_legislativo.dart';
import '../providers/legislativo_providers.dart';
import '../widgets/estados_legislativo.dart';
import '../widgets/painel_kpis.dart';
import '../widgets/painel_listas.dart';
import '../widgets/painel_sync_card.dart';

/// Painel do Legislativo: indicadores, ultimas tramitacoes, proximas sessoes,
/// emendas de terceiros, status da sincronizacao e atalhos.
class LegislativoPainelPage extends ConsumerWidget {
  const LegislativoPainelPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(temPermissaoProvider(Permissoes.legislativoVer))) {
      return const SemPermissao(titulo: 'Legislativo');
    }
    final async = ref.watch(legislativoPainelProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Legislativo')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(legislativoPainelProvider);
          await ref
              .read(legislativoPainelProvider.future)
              .catchError((_) => _vazio);
        },
        child: async.when(
          loading: () => const CarregandoLegislativo(linhas: 6, altura: 96),
          error: (e, _) => ErroLegislativoView(
            mensagem: mensagemDeErro(e),
            onTentar: () => ref.invalidate(legislativoPainelProvider),
          ),
          data: (p) => _Conteudo(painel: p),
        ),
      ),
    );
  }
}

const _vazio = PainelLegislativo(kpis: KpisLegislativo(), sync: StatusSync());

class _Conteudo extends StatelessWidget {
  const _Conteudo({required this.painel});
  final PainelLegislativo painel;

  @override
  Widget build(BuildContext context) {
    final p = painel;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        if (!p.sync.configurada) ...[
          const _AvisoCasa(),
          const SizedBox(height: 12),
        ],
        _Atalhos(naoLidos: p.kpis.alertasNaoLidos),
        const SizedBox(height: 12),
        PainelKpis(kpis: p.kpis),
        const SizedBox(height: 2),
        UltimasTramitacoesCard(itens: p.ultimasTramitacoes),
        const SizedBox(height: 12),
        ProximasSessoesCard(sessoes: p.proximasSessoes),
        const SizedBox(height: 12),
        EmendasTerceirosCard(emendas: p.emendasTerceiros),
        const SizedBox(height: 12),
        PainelSyncCard(sync: p.sync),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _AvisoCasa extends StatelessWidget {
  const _AvisoCasa();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.tertiaryContainer.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: cs.onTertiaryContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'A Casa legislativa deste gabinete ainda não está configurada. '
              'Peça a quem administra o gabinete para configurar a fonte e o '
              'parlamentar pelo painel web; depois disso as proposições chegam '
              'com a sincronização.',
              style: TextStyle(color: cs.onTertiaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}

class _Atalhos extends ConsumerWidget {
  const _Atalhos({required this.naoLidos});
  final int naoLidos;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gerencia = ref.watch(
      temPermissaoProvider(Permissoes.legislativoGerenciar),
    );
    Widget botao(IconData i, String r, String rota, {int badge = 0}) =>
        Expanded(
          child: OutlinedButton(
            onPressed: () => context.push(rota),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Badge(
                  isLabelVisible: badge > 0,
                  label: Text(badge > 99 ? '99+' : '$badge'),
                  child: Icon(i, size: 22),
                ),
                const SizedBox(height: 4),
                Text(r, style: const TextStyle(fontSize: 12)),
              ],
            ),
          ),
        );
    return Column(
      children: [
        Row(
          children: [
            botao(
              Icons.description_outlined,
              'Proposições',
              '$rotaRaizLegislativo/proposicoes',
            ),
            const SizedBox(width: 8),
            botao(
              Icons.event_rounded,
              'Sessões',
              '$rotaRaizLegislativo/sessoes',
            ),
            const SizedBox(width: 8),
            botao(
              Icons.notifications_none_rounded,
              'Alertas',
              '$rotaRaizLegislativo/alertas',
              badge: naoLidos,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            botao(Icons.person_search_outlined, 'Monitorados', rotaMonitorados),
            const SizedBox(width: 8),
            if (gerencia)
              botao(
                Icons.settings_outlined,
                'Configuração',
                rotaConfiguracaoLegislativo,
              )
            else
              const Expanded(child: SizedBox.shrink()),
            const SizedBox(width: 8),
            const Expanded(child: SizedBox.shrink()),
          ],
        ),
      ],
    );
  }
}
