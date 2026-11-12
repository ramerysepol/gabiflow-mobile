import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../data/models/ideia.dart';
import '../../domain/ideia_filtros.dart';
import '../../domain/ideia_navegacao.dart';
import '../../domain/ideias_permissoes.dart';
import '../providers/ideias_providers.dart';
import '../widgets/cartao_ideia.dart';
import '../widgets/filtros_ideias_sheet.dart';
import '../widgets/ideias_comuns.dart';

/// Proposições: pipeline Ideia -> Motor -> Proposição (mesma fonte da web:
/// /api/ai/ideias?limit=100, filtros locais por status, esfera e título).
class ProposicoesPage extends ConsumerWidget {
  const ProposicoesPage({super.key});

  void _abrir(BuildContext context, Ideia i) {
    final destino = i.projetoLeiId != null
        ? rotaProjeto(i.projetoLeiId!)
        : rotaIdeia(i.id);
    context.push(destino);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(temPermissaoProvider(PermissoesIdeias.listar))) {
      return const SemPermissao(titulo: 'Proposições');
    }
    final f = ref.watch(filtrosProposicoesProvider);
    final lista = ref.watch(ideiasListaProvider('todos'));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Proposições'),
        actions: [
          IconButton(
            tooltip: 'Ideias',
            icon: const Icon(Icons.lightbulb_outline),
            onPressed: () => context.push('/home/ideias'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenH,
              8,
              AppSpacing.screenH,
              8,
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Buscar ideias',
                      isDense: true,
                    ),
                    onChanged: (v) =>
                        ref.read(filtrosProposicoesProvider.notifier).state = f
                            .copyWith(busca: v),
                  ),
                ),
                const SizedBox(width: 8),
                Badge(
                  isLabelVisible: f.ativos > 0,
                  label: Text('${f.ativos}'),
                  child: IconButton.outlined(
                    tooltip: 'Filtros',
                    icon: const Icon(Icons.filter_list),
                    onPressed: () async {
                      final novo = await mostrarFiltrosIdeias(
                        context,
                        f,
                        comEsfera: true,
                      );
                      if (novo != null)
                        ref.read(filtrosProposicoesProvider.notifier).state =
                            novo;
                    },
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(ideiasListaProvider('todos'));
                try {
                  await ref.read(ideiasListaProvider('todos').future);
                } catch (_) {}
              },
              child: lista.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => ListView(
                  children: [
                    EstadoErro(
                      e,
                      aoTentar: () =>
                          ref.invalidate(ideiasListaProvider('todos')),
                    ),
                  ],
                ),
                data: (pag) {
                  final todas = pag.itens;
                  final itens = filtrarIdeias(todas, f);
                  return NotificationListener<ScrollNotification>(
                    onNotification: (n) {
                      if (n.metrics.extentAfter < 300) {
                        ref
                            .read(ideiasListaProvider('todos').notifier)
                            .carregarMais();
                      }
                      return false;
                    },
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.screenH,
                        0,
                        AppSpacing.screenH,
                        32,
                      ),
                      children: [
                        _Resumo(resumirPipeline(todas)),
                        const SizedBox(height: 12),
                        if (itens.isEmpty)
                          EstadoVazio(
                            titulo: todas.isEmpty
                                ? 'Nenhuma ideia no pipeline ainda'
                                : 'Nada com estes filtros',
                            texto: todas.isEmpty
                                ? 'Crie ideias para iniciar o pipeline legislativo.'
                                : null,
                            acao: todas.isEmpty
                                ? FilledButton(
                                    onPressed: () =>
                                        context.push('/home/ideias'),
                                    child: const Text('Ir para Ideias'),
                                  )
                                : null,
                          )
                        else
                          for (final i in itens) ...[
                            CartaoIdeia(
                              ideia: i,
                              aoTocar: () => _abrir(context, i),
                              rodape: i.projetoLeiId != null
                                  ? Align(
                                      alignment: Alignment.centerLeft,
                                      child: Pilula(
                                        'Ver ${i.projetoTipo != null && i.projetoTipo != 'PL' ? i.projetoTipo : 'projeto'}',
                                        const Color(0xFF7C3AED),
                                        icone: Icons.description_outlined,
                                      ),
                                    )
                                  : null,
                            ),
                            const SizedBox(height: 10),
                          ],
                        if (!pag.fim)
                          Center(
                            child: TextButton(
                              onPressed: () => ref
                                  .read(ideiasListaProvider('todos').notifier)
                                  .carregarMais(),
                              child: const Text('Carregar mais'),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Resumo extends StatelessWidget {
  const _Resumo(this.r);
  final ResumoPipeline r;

  @override
  Widget build(BuildContext context) {
    Widget n(String rotulo, int v, Color c) => Expanded(
      child: Column(
        children: [
          Text(
            '$v',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: c,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            rotulo,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
    );
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            n('Ideias', r.total, Theme.of(context).colorScheme.onSurface),
            n('Analisadas pelo Motor', r.analisadas, AppColors.infoLight),
            n('Proposições geradas', r.geradas, const Color(0xFF7C3AED)),
            n('Selo verde', r.verdes, AppColors.successLight),
          ],
        ),
      ),
    );
  }
}
