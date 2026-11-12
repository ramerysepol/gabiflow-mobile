import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/shimmer_skeleton.dart';
import '../../../whatsapp/presentation/widgets/whatsapp_send_sheet.dart';
import '../../data/models/constituent_filters.dart';
import '../providers/constituent_provider.dart';
import '../widgets/etiquetas/etiquetas_sheet.dart';
import '../providers/selecao_municipes_provider.dart';
import '../widgets/lista/barra_selecao_municipes.dart';
import '../widgets/lista/ferramentas_bar.dart';
import '../widgets/lista/filtros_sheet.dart';
import '../widgets/lista/folha_aniversario.dart';
import '../widgets/lista/lista_vazia_municipes_widget.dart';
import '../widgets/lista/filtros_bar.dart';
import '../widgets/lista/municipe_tile.dart';

class ConstituentsListPage extends ConsumerStatefulWidget {
  const ConstituentsListPage({super.key});

  @override
  ConsumerState<ConstituentsListPage> createState() =>
      _ConstituentsListPageState();
}

class _ConstituentsListPageState extends ConsumerState<ConstituentsListPage> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  /// Busca com debounce: 1 requisição a cada pausa de digitação,
  /// não uma por tecla.
  void _onSearchChanged(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) {
        ref.read(constituentListProvider.notifier).search(q);
      }
    });
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(constituentListProvider.notifier).loadMore();
    }
  }

  // ── Seleção múltipla p/ envio de WhatsApp ──────────────────────────────
  // O modo liga pelo chip "WhatsApp > Escolher munícipes" ou pelo toque longo
  // num cartão. Pode estar ligado sem ninguém marcado (estado no provider).
  void _toggleSelecao(String id) {
    HapticFeedback.selectionClick();
    ref.read(selecaoMunicipesProvider.notifier).alternar(id);
  }

  Future<void> _enviarSelecionados() async {
    final ids = ref
        .read(selecaoMunicipesProvider)
        .ids
        .map(int.tryParse)
        .whereType<int>()
        .toList();
    await WhatsAppSendSheet.showBulk(
      context,
      filtros: ConstituentFilters.vazios,
      totalEstimado: ids.length,
      ids: ids,
    );
    if (mounted) ref.read(selecaoMunicipesProvider.notifier).sair();
  }

  Future<void> _etiquetasSelecionados() async {
    final ids = ref
        .read(selecaoMunicipesProvider)
        .ids
        .map(int.tryParse)
        .whereType<int>()
        .toList();
    final estado = ref.read(constituentListProvider);
    await abrirEtiquetas(
      context,
      filtros: estado.filters,
      busca: null,
      idsSelecionados: ids,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(constituentListProvider);
    final selecao = ref.watch(selecaoMunicipesProvider);

    return PopScope(
      // Voltar sai da seleção antes de sair da tela.
      canPop: !selecao.ligado,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) ref.read(selecaoMunicipesProvider.notifier).sair();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              _SearchBar(
                controller: _searchController,
                onSearch: _onSearchChanged,
              ),
              FiltrosBar(
                filters: state.filters,
                onChanged: (f) => ref
                    .read(constituentListProvider.notifier)
                    .aplicarFiltros(f),
              ),
              const FerramentasBar(),
              if (!state.isLoading && state.error == null)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      state.sorteio != null
                          ? 'Sorteado: linha ${state.sorteio!.linha} de ${state.sorteio!.total}'
                          : textoContagemMunicipes(
                              state.total,
                              dica: !selecao.ligado,
                            ),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              if (selecao.ligado)
                BarraSelecaoMunicipes(
                  selecionados: selecao.ids.length,
                  carregados: state.items.length,
                  total: state.total,
                  haMais: state.hasMore,
                  onSair: ref.read(selecaoMunicipesProvider.notifier).sair,
                  onSelecionarCarregados: () => ref
                      .read(selecaoMunicipesProvider.notifier)
                      .selecionar(state.items.map((e) => e.id)),
                  onEtiquetas: _etiquetasSelecionados,
                  onEnviar: _enviarSelecionados,
                ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () =>
                      ref.read(constituentListProvider.notifier).refresh(),
                  child: _buildBody(state),
                ),
              ),
            ],
          ),
        ),
        floatingActionButton: SePodeVer(
          permissao: Permissoes.eleitoresCriar,
          child: FloatingActionButton(
            heroTag: 'fab_constituents',
            onPressed: () {
              HapticFeedback.lightImpact();
              context.push('/home/constituents/new');
            },
            child: const Icon(Icons.person_add_rounded),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(ConstituentListState state) {
    if (state.isLoading) {
      return ListView.separated(
        padding: const EdgeInsets.all(AppSpacing.md),
        itemCount: 8,
        separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (_, __) => ShimmerSkeleton.card(height: 76),
      );
    }

    // Erro real ≠ base vazia: sem isso, falha de rede vira
    // "nenhum munícipe encontrado" e esconde o problema.
    if (state.error != null && state.items.isEmpty) {
      return AppEmptyState(
        title: 'Não foi possível carregar',
        subtitle: state.error!,
        actionLabel: 'Tentar novamente',
        onAction: () => ref.read(constituentListProvider.notifier).refresh(),
      );
    }

    if (state.items.isEmpty) {
      final notifier = ref.read(constituentListProvider.notifier);
      return ListaVaziaMunicipesWidget(
        estado: state,
        onLimpar: () {
          _searchController.clear();
          notifier.limparTudo();
        },
        onEscolherData: () async {
          final novo = await abrirFolhaAniversario(
            context,
            state.filters,
            aniversariantesHoje: ref
                .read(constituentFacetsProvider)
                .valueOrNull
                ?.aniversariantesHoje,
          );
          if (novo != null) notifier.aplicarFiltros(novo);
        },
        onAjustar: () async {
          final novo = await abrirFiltrosMunicipes(context, state.filters);
          if (novo != null) notifier.aplicarFiltros(novo);
        },
        onCadastrar: () => context.push('/home/constituents/new'),
      );
    }

    return ListView.separated(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.xxl,
      ),
      itemCount: state.items.length + (state.isLoadingMore ? 1 : 0),
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.xs),
      itemBuilder: (ctx, i) {
        if (i == state.items.length) {
          return const Padding(
            padding: EdgeInsets.all(AppSpacing.md),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final c = state.items[i];
        return MunicipeTile(
          constituent: c,
          index: i,
          modoSelecao: ref.watch(selecaoMunicipesProvider).ligado,
          selecionado: ref.watch(selecaoMunicipesProvider).ids.contains(c.id),
          onToggleSelecao: () => _toggleSelecao(c.id),
        ).animate().fadeIn(delay: Duration(milliseconds: i * 30));
      },
    );
  }
}

// ── Search bar ───────────────────────────────────────────────────────────────

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.controller, required this.onSearch});

  final TextEditingController controller;
  final ValueChanged<String> onSearch;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: SearchBar(
        controller: controller,
        hintText: 'Buscar munícipe...',
        leading: const Icon(Icons.search_rounded),
        trailing: [
          if (controller.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear_rounded),
              onPressed: () {
                controller.clear();
                onSearch('');
              },
            ),
        ],
        onChanged: onSearch,
        elevation: const WidgetStatePropertyAll(1),
      ),
    );
  }
}

/// "31 munícipes · toque e segure para selecionar" (a dica some no modo de
/// seleção e com a lista vazia).
String textoContagemMunicipes(int total, {required bool dica}) {
  final base = total == 1 ? '1 munícipe' : '$total munícipes';
  return dica && total > 0 ? '$base · toque e segure para selecionar' : base;
}
