import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/network/friendly_error.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/shimmer_skeleton.dart';
import '../../data/models/demanda_extras.dart';
import '../../data/models/demanda_filtros.dart';
import '../../data/models/demanda_model.dart';
import '../../data/models/demanda_vocab.dart';
import '../providers/demanda_providers.dart';
import '../providers/filtros_salvos_providers.dart';
import '../providers/selecao_demandas_provider.dart';
import '../widgets/demanda_acoes_massa_barra.dart';
import '../widgets/demanda_selecao_cabecalho.dart';
import '../widgets/demanda_faixa_hoje.dart';
import '../widgets/demanda_filtros_salvos_barra.dart';
import '../widgets/demanda_filtros_sheet.dart';
import '../widgets/demanda_mesa_busca.dart';
import '../widgets/demanda_mesa_item.dart';
import '../widgets/demanda_mesa_cabecalho.dart';
import '../widgets/demanda_salvar_filtro_dialog.dart';
import '../widgets/rolavel_vazio.dart';

/// Mesa de Demandas 2.0: busca, ações (Quadro, Painel, Ordenar), faixa Hoje,
/// abas por status e lista paginada.
class DemandasMesaPage extends ConsumerStatefulWidget {
  const DemandasMesaPage({super.key, this.somenteAtrasadas = false});

  /// Abre já filtrada nas demandas atrasadas (push agregado).
  final bool somenteAtrasadas;

  @override
  ConsumerState<DemandasMesaPage> createState() => _DemandasMesaPageState();
}

class _DemandasMesaPageState extends ConsumerState<DemandasMesaPage>
    with SingleTickerProviderStateMixin {
  // null = "Todas".
  static const List<String?> _abas = [null, ...DemandaVocab.statusLista];

  late final TabController _tabs = TabController(
    length: _abas.length,
    vsync: this,
  );
  final _rolagem = ScrollController();
  final _busca = TextEditingController();

  @override
  void initState() {
    super.initState();
    _rolagem.addListener(() {
      if (_rolagem.position.pixels >= _rolagem.position.maxScrollExtent - 240) {
        ref.read(demandaListaProvider.notifier).carregarMais();
      }
    });
    // Caso os filtros já estejam carregados quando a Mesa reabre.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.somenteAtrasadas) {
        final n = ref.read(demandaListaProvider.notifier);
        n.aplicar(const DemandaFiltros(atrasadas: true));
        ref.read(filtrosSalvosProvider.notifier).padraoAplicado = true;
        return;
      }
      _aplicarPadrao(ref.read(filtrosSalvosProvider));
    });
    _tabs.addListener(() {
      if (_tabs.indexIsChanging) return;
      final status = _abas[_tabs.index];
      final atual = ref.read(demandaListaProvider).filtros.status;
      if (status != atual) {
        ref.read(demandaListaProvider.notifier).selecionarStatus(status);
      }
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    _rolagem.dispose();
    _busca.dispose();
    super.dispose();
  }

  Future<void> _abrirFiltros(DemandaFiltros atual) async {
    final novo = await mostrarFiltrosDemanda(context, atual);
    if (novo != null && mounted) {
      ref.read(demandaListaProvider.notifier).aplicar(novo);
    }
  }

  Future<void> _salvarFiltroAtual(DemandaFiltros atual) async {
    if (atual.ativos == 0) {
      _aviso('Aplique ao menos um filtro antes de salvar.');
      return;
    }
    final r = await pedirNomeFiltro(context);
    if (r == null || !mounted) return;
    try {
      await ref
          .read(filtrosSalvosProvider.notifier)
          .salvar(r.nome, atual, padrao: r.padrao);
      _aviso('Filtro "${r.nome}" salvo.');
    } catch (e) {
      _aviso(mensagemAmigavel(e));
    }
  }

  void _aviso(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  /// Aplica o filtro padrão do usuário uma vez por sessão, se a Mesa estiver limpa.
  void _aplicarPadrao(FiltrosSalvosState s) {
    final n = ref.read(filtrosSalvosProvider.notifier);
    if (s.carregando || n.padraoAplicado) return;
    n.padraoAplicado = true;
    final atual = ref.read(demandaListaProvider).filtros;
    final p = s.padrao;
    if (p != null && atual.ativos == 0 && atual.status == null) {
      ref.read(demandaListaProvider.notifier).aplicar(p.filtros);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(demandaListaProvider);
    final notifier = ref.read(demandaListaProvider.notifier);

    ref.listen<FiltrosSalvosState>(
      filtrosSalvosProvider,
      (_, s) => _aplicarPadrao(s),
    );

    // Faixa "Hoje" pode trocar a aba (ex.: Aguardando retorno).
    ref.listen<String?>(demandaListaProvider.select((s) => s.filtros.status), (
      _,
      status,
    ) {
      final i = _abas.indexOf(status);
      if (i >= 0 && i != _tabs.index) _tabs.animateTo(i);
    });

    final selecao = ref.watch(selecaoDemandasProvider);
    final selNotifier = ref.read(selecaoDemandasProvider.notifier);

    return PopScope(
      canPop: !selecao.ativo,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) selNotifier.cancelar();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              if (selecao.ativo)
                DemandaSelecaoCabecalho(
                  selecionadas: selecao.total,
                  aoSelecionarTodas: () =>
                      selNotifier.selecionarTodas(state.items.map((d) => d.id)),
                  aoCancelar: selNotifier.cancelar,
                ),
              DemandaMesaBusca(
                controlador: _busca,
                filtros: state.filtros,
                aoBuscar: notifier.buscar,
                aoLimpar: () {
                  _busca.clear();
                  notifier.aplicar(state.filtros.copyWith(busca: ''));
                  FocusScope.of(context).unfocus();
                },
                aoFiltrar: () => _abrirFiltros(state.filtros),
              ),
              if (!selecao.ativo)
                DemandaMesaCabecalho(
                  ordem: state.filtros.ordem,
                  aoOrdenar: (o) =>
                      notifier.aplicar(state.filtros.copyWith(ordem: o)),
                  aoSalvar: () => _salvarFiltroAtual(state.filtros),
                ),
              DemandaFiltrosSalvosBarra(
                atual: state.filtros,
                aoAplicar: notifier.aplicar,
              ),
              DemandaFaixaHoje(
                contadores: state.contadores,
                filtros: state.filtros,
                onAplicar: notifier.aplicar,
              ),
              const SizedBox(height: 4),
              TabBar(
                controller: _tabs,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: [for (final s in _abas) _aba(s, state.contadores)],
              ),
              const Divider(height: 1),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => notifier.recarregar(silencioso: true),
                  child: _corpo(state),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: selecao.ativo
            ? const DemandaAcoesMassaBarra()
            : null,
        floatingActionButton: selecao.ativo
            ? null
            : SePodeVer(
                permissao: Permissoes.demandasCriar,
                child: FloatingActionButton.extended(
                  heroTag: 'fab_demandas',
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    context.push('/home/demands/new');
                  },
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Nova demanda'),
                ),
              ),
      ),
    );
  }

  Tab _aba(String? status, DemandaContadores c) {
    final n = status == null
        ? c.porStatus.values.fold<int>(0, (a, b) => a + b)
        : c.status(status);
    final rotulo = status == null ? 'Todas' : DemandaVocab.status(status);
    return Tab(text: n > 0 ? '$rotulo ($n)' : rotulo);
  }

  Widget _corpo(DemandaListaState state) {
    if (state.carregando && state.items.isEmpty) {
      return ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.md),
        itemCount: 6,
        separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (_, __) => ShimmerSkeleton.card(height: 96),
      );
    }
    if (state.erro != null && state.items.isEmpty) {
      return RolavelVazio(
        child: AppEmptyState(
          title: 'Não foi possível carregar',
          subtitle: state.erro!,
          actionLabel: 'Tentar de novo',
          onAction: () => ref.read(demandaListaProvider.notifier).recarregar(),
        ),
      );
    }
    if (state.items.isEmpty) {
      final filtrando =
          state.filtros.ativos > 0 ||
          state.filtros.busca.isNotEmpty ||
          state.filtros.status != null;
      return RolavelVazio(
        child: AppEmptyState(
          title: filtrando ? 'Nenhuma demanda encontrada' : 'Mesa vazia',
          subtitle: filtrando
              ? 'Ajuste a busca, a aba ou os filtros.'
              : 'Registre a primeira demanda tocando em "Nova demanda".',
          actionLabel: filtrando ? null : 'Nova demanda',
          onAction: filtrando ? null : () => context.push('/home/demands/new'),
        ),
      );
    }
    return ListView.separated(
      controller: _rolagem,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        96,
      ),
      itemCount: state.items.length + (state.carregandoMais ? 1 : 0),
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (_, i) {
        if (i == state.items.length) {
          return const Padding(
            padding: EdgeInsets.all(AppSpacing.md),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        return DemandaMesaItem(demanda: state.items[i]);
      },
    );
  }
}
