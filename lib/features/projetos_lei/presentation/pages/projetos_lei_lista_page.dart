import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../ideias/domain/lista_paginada.dart';
import '../../data/projeto_lei_models.dart';
import '../../data/projetos_lei_datasource.dart';
import '../../domain/permissoes_projetos.dart';
import '../../domain/tipo_proposicao.dart';
import '../providers/projetos_lei_providers.dart';
import '../widgets/cartao_projeto.dart';
import '../widgets/comuns.dart';

/// Lista de projetos de lei e proposicoes (GET /api/ai/projetos-lei/save).
class ProjetosLeiListaPage extends ConsumerStatefulWidget {
  const ProjetosLeiListaPage({super.key});

  @override
  ConsumerState<ProjetosLeiListaPage> createState() => _State();
}

class _State extends ConsumerState<ProjetosLeiListaPage> {
  final _busca = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _busca.dispose();
    super.dispose();
  }

  void _aoBuscar(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      ref.read(buscaProjetoProvider.notifier).state = v;
    });
  }

  Future<void> _excluir(ProjetoLeiResumo p) async {
    final ok = await confirmar(
      context,
      titulo: 'Excluir projeto?',
      mensagem: '"${p.tema}" será removido da lista.',
      confirmar: 'Excluir',
      perigoso: true,
    );
    if (!ok || !mounted) return;
    try {
      await ref.read(projetosLeiDataSourceProvider).excluir(p.id);
      ref.invalidate(listaProjetosProvider);
      if (mounted) avisar(context, 'Projeto excluído');
    } on ErroProjetosLei catch (e) {
      if (mounted) avisar(context, e.mensagem);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(temPermissaoProvider(PermissoesProjetos.listar))) {
      return const SemPermissao(titulo: 'Projetos de Lei');
    }
    final lista = ref.watch(listaProjetosProvider);
    final visiveis = ref.watch(projetosVisiveisProvider);
    final status = ref.watch(filtroStatusProjetoProvider);
    final tipo = ref.watch(filtroTipoProjetoProvider);
    final podeCriar = ref.watch(temPermissaoProvider(PermissoesProjetos.criar));

    return Scaffold(
      appBar: AppBar(title: const Text('Projetos de Lei')),
      floatingActionButton: podeCriar
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/home/projetos-lei/novo'),
              icon: const Icon(Icons.auto_awesome),
              label: const Text('Novo com IA'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(listaProjetosProvider);
          try {
            await ref.read(listaProjetosProvider.future);
          } catch (_) {}
        },
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n.metrics.extentAfter < 300) {
              ref.read(listaProjetosProvider.notifier).carregarMais();
            }
            return false;
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            children: [
              TextField(
                controller: _busca,
                onChanged: _aoBuscar,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  hintText: 'Buscar por tema, ementa ou número',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _Filtro('Todos', status.isEmpty, () {
                      ref.read(filtroStatusProjetoProvider.notifier).state = '';
                    }),
                    for (final s in statusProjetos)
                      _Filtro(s.rotulo, status == s.valor, () {
                        ref.read(filtroStatusProjetoProvider.notifier).state =
                            s.valor;
                      }),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _Filtro(
                      'Todos os tipos',
                      tipo == FiltroTipoProjeto.todos,
                      () {
                        ref.read(filtroTipoProjetoProvider.notifier).state =
                            FiltroTipoProjeto.todos;
                      },
                    ),
                    _Filtro('PL', tipo == FiltroTipoProjeto.pl, () {
                      ref.read(filtroTipoProjetoProvider.notifier).state =
                          FiltroTipoProjeto.pl;
                    }),
                    _Filtro(
                      'Outras proposições',
                      tipo == FiltroTipoProjeto.outras,
                      () {
                        ref.read(filtroTipoProjetoProvider.notifier).state =
                            FiltroTipoProjeto.outras;
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              ..._conteudo(lista, visiveis),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _conteudo(
    AsyncValue<ListaPaginada<ProjetoLeiResumo>> lista,
    List<ProjetoLeiResumo> visiveis,
  ) {
    if (lista.isLoading && !lista.hasValue) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (lista.hasError && !lista.hasValue) {
      return [
        SizedBox(
          height: 320,
          child: EstadoErro(
            erro: lista.error!,
            aoTentar: () => ref.invalidate(listaProjetosProvider),
          ),
        ),
      ];
    }
    if (visiveis.isEmpty) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Center(child: Text('Nenhum projeto encontrado.')),
        ),
      ];
    }
    return [
      for (final p in visiveis)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: CartaoProjeto(
            p: p,
            aoTocar: () => context.push('/home/projetos-lei/${p.id}'),
            aoExcluir:
                ref.watch(temPermissaoProvider(PermissoesProjetos.excluir))
                ? () => _excluir(p)
                : null,
          ),
        ),
      if (!(lista.valueOrNull?.fim ?? true))
        Center(
          child: TextButton(
            onPressed: () =>
                ref.read(listaProjetosProvider.notifier).carregarMais(),
            child: const Text('Carregar mais'),
          ),
        ),
    ];
  }
}

class _Filtro extends StatelessWidget {
  const _Filtro(this.rotulo, this.ativo, this.aoTocar);
  final String rotulo;
  final bool ativo;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 6),
    child: ChoiceChip(
      label: Text(rotulo),
      selected: ativo,
      onSelected: (_) => aoTocar(),
      visualDensity: VisualDensity.compact,
    ),
  );
}
