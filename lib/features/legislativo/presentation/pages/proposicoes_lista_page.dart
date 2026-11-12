import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../data/models/filtros.dart';
import '../../domain/rotas_legislativo.dart';
import '../providers/proposicoes_providers.dart';
import '../widgets/estados_legislativo.dart';
import '../widgets/proposicao_card.dart';
import '../widgets/proposicao_filtros_sheet.dart';

/// Lista de proposicoes com busca, filtros e rolagem infinita.
class ProposicoesListaPage extends ConsumerStatefulWidget {
  const ProposicoesListaPage({
    super.key,
    this.filtrosIniciais = const ProposicaoFiltros(),
  });

  /// Vem da query da rota (ex.: toque num indicador do painel).
  final ProposicaoFiltros filtrosIniciais;

  @override
  ConsumerState<ProposicoesListaPage> createState() =>
      _ProposicoesListaPageState();
}

class _ProposicoesListaPageState extends ConsumerState<ProposicoesListaPage> {
  late final ProposicaoFiltros _inicial = widget.filtrosIniciais;
  final _busca = TextEditingController();
  final _rolagem = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _rolagem.addListener(() {
      if (_rolagem.position.pixels >= _rolagem.position.maxScrollExtent - 300) {
        ref.read(listaProposicoesProvider(_inicial).notifier).carregarMais();
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _busca.dispose();
    _rolagem.dispose();
    super.dispose();
  }

  void _aoDigitar(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      final n = ref.read(listaProposicoesProvider(_inicial).notifier);
      n.aplicar(
        ref.read(listaProposicoesProvider(_inicial)).filtros.copyWith(q: v),
      );
    });
  }

  Future<void> _abrirFiltros() async {
    final atuais = ref.read(listaProposicoesProvider(_inicial)).filtros;
    final novos = await abrirFiltrosProposicoes(context, atuais);
    if (novos != null) {
      ref.read(listaProposicoesProvider(_inicial).notifier).aplicar(novos);
    }
  }

  void _limpar() {
    _busca.clear();
    ref
        .read(listaProposicoesProvider(_inicial).notifier)
        .aplicar(const ProposicaoFiltros());
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(temPermissaoProvider(Permissoes.legislativoVer))) {
      return const SemPermissao(titulo: 'Proposições');
    }
    final s = ref.watch(listaProposicoesProvider(_inicial));
    final notifier = ref.read(listaProposicoesProvider(_inicial).notifier);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Proposições'),
        actions: [
          IconButton(
            tooltip: 'Filtros',
            onPressed: _abrirFiltros,
            icon: Badge(
              isLabelVisible: s.filtros.ativos > 0,
              label: Text('${s.filtros.ativos}'),
              child: const Icon(Icons.filter_list_rounded),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: TextField(
              controller: _busca,
              onChanged: _aoDigitar,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Número, ementa, autoria ou palavra-chave',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: s.filtros.vazio
                    ? null
                    : IconButton(
                        tooltip: 'Limpar busca e filtros',
                        onPressed: _limpar,
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
          ),
          if (ref.watch(temPermissaoProvider(Permissoes.legislativoGerenciar)))
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 4),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => context.push(rotaNovaProposicao),
                      icon: const Icon(Icons.post_add_rounded, size: 18),
                      label: const Text('Nova manual'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => context.push(rotaImportarProposicao),
                      icon: const Icon(Icons.link_rounded, size: 18),
                      label: const Text('Importar pelo link'),
                    ),
                  ),
                ],
              ),
            ),
          if (!s.carregando && s.erro == null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 2, 20, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '${s.total} proposiç${s.total == 1 ? 'ão' : 'ões'}',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ),
            ),
          Expanded(child: _corpo(s, notifier)),
        ],
      ),
    );
  }

  Widget _corpo(ListaProposicoesState s, ListaProposicoesNotifier n) {
    if (s.carregando && s.items.isEmpty) {
      return const CarregandoLegislativo(altura: 120);
    }
    if (s.erro != null) {
      return ErroLegislativoView(mensagem: s.erro!, onTentar: n.recarregar);
    }
    if (s.items.isEmpty) {
      return RefreshIndicator(
        onRefresh: n.recarregar,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            VazioLegislativo(
              icone: Icons.description_outlined,
              titulo: s.filtros.vazio
                  ? 'Nenhuma proposição ainda'
                  : 'Nenhuma proposição encontrada',
              descricao: s.filtros.vazio
                  ? 'As proposições chegam com a sincronização da Casa.'
                  : 'Ajuste a busca ou limpe os filtros.',
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: n.recarregar,
      child: ListView.builder(
        controller: _rolagem,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: s.items.length + 1,
        itemBuilder: (_, i) {
          if (i < s.items.length) return ProposicaoCard(proposicao: s.items[i]);
          if (s.carregandoMais) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (s.erroMais != null) {
            return TextButton(
              onPressed: n.carregarMais,
              child: Text('${s.erroMais} Toque para tentar de novo.'),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}
