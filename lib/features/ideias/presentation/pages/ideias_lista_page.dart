import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../domain/ideia_filtros.dart';
import '../../domain/ideia_navegacao.dart';
import '../../domain/ideias_permissoes.dart';
import '../providers/ideias_providers.dart';
import '../widgets/cartao_ideia.dart';
import '../widgets/filtros_ideias_sheet.dart';
import '../widgets/ideias_comuns.dart';

/// Ideias Legislativas: lista com busca e filtro de status (como a web).
class IdeiasListaPage extends ConsumerStatefulWidget {
  const IdeiasListaPage({super.key});

  @override
  ConsumerState<IdeiasListaPage> createState() => _State();
}

class _State extends ConsumerState<IdeiasListaPage> {
  Future<void> _filtrar() async {
    final atual = ref.read(filtrosIdeiasProvider);
    final novo = await mostrarFiltrosIdeias(context, atual, comEsfera: false);
    if (novo != null) ref.read(filtrosIdeiasProvider.notifier).state = novo;
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(temPermissaoProvider(PermissoesIdeias.listar))) {
      return const SemPermissao(titulo: 'Ideias');
    }
    final f = ref.watch(filtrosIdeiasProvider);
    final lista = ref.watch(ideiasListaProvider(f.status));
    final podeCriar = ref.watch(temPermissaoProvider(PermissoesIdeias.criar));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ideias legislativas'),
        actions: [
          IconButton(
            tooltip: 'Proposições',
            icon: const Icon(Icons.account_tree_outlined),
            onPressed: () => context.push('/home/proposicoes'),
          ),
        ],
      ),
      floatingActionButton: podeCriar
          ? FloatingActionButton.extended(
              onPressed: () async {
                final criada = await context.push<bool>('/home/ideias/nova');
                if (criada == true) invalidarIdeias(ref);
              },
              icon: const Icon(Icons.add),
              label: const Text('Nova ideia'),
            )
          : null,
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
                      hintText: 'Buscar pelo título',
                      isDense: true,
                    ),
                    onChanged: (v) =>
                        ref.read(filtrosIdeiasProvider.notifier).state = f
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
                    onPressed: _filtrar,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(ideiasListaProvider(f.status));
                try {
                  await ref.read(ideiasListaProvider(f.status).future);
                } catch (_) {}
              },
              child: lista.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => ListView(
                  children: [
                    EstadoErro(
                      e,
                      aoTentar: () =>
                          ref.invalidate(ideiasListaProvider(f.status)),
                    ),
                  ],
                ),
                data: (pag) {
                  final todas = pag.itens;
                  final itens = filtrarIdeias(todas, f);
                  if (itens.isEmpty) {
                    return ListView(
                      children: [
                        EstadoVazio(
                          titulo: 'Nenhuma ideia encontrada',
                          texto: todas.isEmpty
                              ? 'Registre uma ideia: o Motor analisa a constitucionalidade antes de gerar.'
                              : 'Nenhuma ideia combina com a busca e os filtros.',
                        ),
                      ],
                    );
                  }
                  return NotificationListener<ScrollNotification>(
                    onNotification: (n) {
                      if (n.metrics.extentAfter < 300) {
                        ref
                            .read(ideiasListaProvider(f.status).notifier)
                            .carregarMais();
                      }
                      return false;
                    },
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.screenH,
                        4,
                        AppSpacing.screenH,
                        96,
                      ),
                      itemCount: itens.length + (pag.fim ? 0 : 1),
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => i == itens.length
                          ? Center(
                              child: TextButton(
                                onPressed: () => ref
                                    .read(
                                      ideiasListaProvider(f.status).notifier,
                                    )
                                    .carregarMais(),
                                child: const Text('Carregar mais'),
                              ),
                            )
                          : CartaoIdeia(
                              ideia: itens[i],
                              aoTocar: () =>
                                  context.push(rotaIdeia(itens[i].id)),
                            ),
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
