import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/legislativo_datasource.dart';
import '../../data/datasources/legislativo_http.dart';
import '../../data/models/detalhe_model.dart';
import '../../data/models/filtros.dart';
import '../../data/models/proposicao_model.dart';
import 'legislativo_providers.dart';

// ── Lista paginada ──────────────────────────────────────────────────────────

class ListaProposicoesState {
  const ListaProposicoesState({
    required this.filtros,
    this.items = const [],
    this.total = 0,
    this.pagina = 0,
    this.carregando = true,
    this.carregandoMais = false,
    this.erro,
    this.erroMais,
  });

  final ProposicaoFiltros filtros;
  final List<Proposicao> items;
  final int total;
  final int pagina;
  final bool carregando;
  final bool carregandoMais;
  final String? erro;
  final String? erroMais;

  bool get temMais => items.length < total;
}

class ListaProposicoesNotifier
    extends
        AutoDisposeFamilyNotifier<ListaProposicoesState, ProposicaoFiltros> {
  static const _limite = 20;
  int _geracao = 0;

  @override
  ListaProposicoesState build(ProposicaoFiltros arg) {
    Future.microtask(() => _carregar(arg));
    return ListaProposicoesState(filtros: arg);
  }

  Future<void> recarregar() => _carregar(state.filtros);

  /// Troca os filtros e volta para a primeira pagina.
  Future<void> aplicar(ProposicaoFiltros novos) => _carregar(novos);

  Future<void> _carregar(ProposicaoFiltros f) async {
    final geracao = ++_geracao;
    state = ListaProposicoesState(
      filtros: f,
      items: state.items,
      total: state.total,
      carregando: true,
    );
    try {
      final r = await ref
          .read(legislativoDataSourceProvider)
          .proposicoes(f, pagina: 1, limite: _limite);
      if (geracao != _geracao) return;
      state = ListaProposicoesState(
        filtros: f,
        items: r.items,
        total: r.total,
        pagina: r.pagina,
        carregando: false,
      );
    } catch (e) {
      if (geracao != _geracao) return;
      state = ListaProposicoesState(
        filtros: f,
        carregando: false,
        erro: mensagemDeErro(e),
      );
    }
  }

  Future<void> carregarMais() async {
    if (state.carregando || state.carregandoMais || !state.temMais) return;
    final geracao = _geracao;
    final s = state;
    state = ListaProposicoesState(
      filtros: s.filtros,
      items: s.items,
      total: s.total,
      pagina: s.pagina,
      carregando: false,
      carregandoMais: true,
    );
    try {
      final r = await ref
          .read(legislativoDataSourceProvider)
          .proposicoes(s.filtros, pagina: s.pagina + 1, limite: _limite);
      if (geracao != _geracao) return;
      state = ListaProposicoesState(
        filtros: s.filtros,
        items: [...s.items, ...r.items],
        total: r.total,
        pagina: r.pagina,
        carregando: false,
      );
    } catch (e) {
      if (geracao != _geracao) return;
      state = ListaProposicoesState(
        filtros: s.filtros,
        items: s.items,
        total: s.total,
        pagina: s.pagina,
        carregando: false,
        erroMais: mensagemDeErro(e),
      );
    }
  }
}

final listaProposicoesProvider = NotifierProvider.autoDispose
    .family<ListaProposicoesNotifier, ListaProposicoesState, ProposicaoFiltros>(
      ListaProposicoesNotifier.new,
    );

// ── Detalhe ─────────────────────────────────────────────────────────────────

class ProposicaoDetalheNotifier
    extends AutoDisposeFamilyAsyncNotifier<ProposicaoDetalhe, int> {
  @override
  Future<ProposicaoDetalhe> build(int arg) =>
      ref.watch(legislativoDataSourceProvider).proposicao(arg);

  LegislativoDataSource get _ds => ref.read(legislativoDataSourceProvider);

  Future<void> _aplicar(ProposicaoDetalhe? novo) async {
    if (novo != null) {
      state = AsyncData(novo);
    } else {
      state = AsyncData(await _ds.proposicao(arg));
    }
  }

  /// Recarrega em silêncio (mantém a tela; erro mantém o que já está nela).
  Future<void> atualizar() async {
    try {
      state = AsyncData(await _ds.proposicao(arg));
    } catch (_) {}
  }

  /// Mantem o provider vivo enquanto a operacao longa roda (o usuario pode sair da tela).
  Future<T> _viva<T>(Future<T> Function() f) async {
    final link = ref.keepAlive();
    try {
      return await f();
    } finally {
      link.close();
    }
  }

  Future<void> salvarNotas(Map<String, dynamic> campos) =>
      _viva(() async => _aplicar(await _ds.atualizarProposicao(arg, campos)));

  Future<void> novaTramitacao(Map<String, dynamic> payload) =>
      _viva(() async => _aplicar(await _ds.criarTramitacao(arg, payload)));

  /// Devolve o resumo da sincronizacao para a tela mostrar.
  Future<String?> sincronizar() => _viva(() async {
    final r = await _ds.sincronizarProposicao(arg);
    await _aplicar(r.proposicao);
    return r.sync.erro;
  });

  Future<void> reimportar() =>
      _viva(() async => _aplicar(await _ds.reimportarPeloLink(arg)));
}

final proposicaoDetalheProvider = AsyncNotifierProvider.autoDispose
    .family<ProposicaoDetalheNotifier, ProposicaoDetalhe, int>(
      ProposicaoDetalheNotifier.new,
    );
