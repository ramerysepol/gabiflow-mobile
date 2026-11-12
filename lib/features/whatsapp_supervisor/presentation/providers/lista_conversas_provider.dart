import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/conversa_models.dart';
import '../../domain/filtros_conversas.dart';
import 'supervisor_providers.dart';

const _tamanhoPagina = 50;

final filtrosConversasProvider = StateProvider<FiltrosConversas>(
  (ref) => FiltrosConversas.vazio,
);

class ListaConversasState {
  const ListaConversasState({
    this.itens = const [],
    this.total = 0,
    this.atendentes = const [],
    this.contagemPorAtendente = const {},
    this.semAtendente = 0,
    this.carregando = true,
    this.carregandoMais = false,
    this.erro,
  });
  final List<ConversaSupervisor> itens;
  final int total;
  final List<AtendenteOpcao> atendentes;
  final Map<int, int> contagemPorAtendente;
  final int semAtendente;
  final bool carregando;
  final bool carregandoMais;
  final Object? erro;

  bool get temMais => itens.length < total;

  ListaConversasState copiar({
    List<ConversaSupervisor>? itens,
    int? total,
    List<AtendenteOpcao>? atendentes,
    Map<int, int>? contagemPorAtendente,
    int? semAtendente,
    bool? carregando,
    bool? carregandoMais,
    Object? erro,
    bool limparErro = false,
  }) => ListaConversasState(
    itens: itens ?? this.itens,
    total: total ?? this.total,
    atendentes: atendentes ?? this.atendentes,
    contagemPorAtendente: contagemPorAtendente ?? this.contagemPorAtendente,
    semAtendente: semAtendente ?? this.semAtendente,
    carregando: carregando ?? this.carregando,
    carregandoMais: carregandoMais ?? this.carregandoMais,
    erro: limparErro ? null : (erro ?? this.erro),
  );
}

/// Lista paginada de conversas; recarrega do zero quando os filtros mudam.
class ListaConversasNotifier extends StateNotifier<ListaConversasState> {
  ListaConversasNotifier(this._ref) : super(const ListaConversasState()) {
    recarregar();
  }
  final Ref _ref;
  int _geracao = 0;

  /// [silencioso]: mantem a lista na tela e recarrega o que ja foi carregado.
  Future<void> recarregar({bool silencioso = false}) async {
    final minha = ++_geracao;
    final filtros = _ref.read(filtrosConversasProvider);
    final quantas = silencioso
        ? state.itens.length.clamp(_tamanhoPagina, 500)
        : _tamanhoPagina;
    if (!silencioso) {
      state = state.copiar(carregando: true, limparErro: true);
    }
    try {
      final p = await _ref
          .read(supervisorDataSourceProvider)
          .conversas(filtros.toQuery(limit: quantas));
      if (minha != _geracao) return;
      state = ListaConversasState(
        itens: p.conversas,
        total: p.total,
        atendentes: p.atendentes,
        contagemPorAtendente: p.contagemPorAtendente,
        semAtendente: p.semAtendente,
        carregando: false,
      );
    } catch (e) {
      if (minha != _geracao) return;
      state = state.copiar(carregando: false, erro: e);
    }
  }

  Future<void> carregarMais() async {
    if (state.carregandoMais || state.carregando || !state.temMais) return;
    final minha = _geracao;
    state = state.copiar(carregandoMais: true);
    try {
      final filtros = _ref.read(filtrosConversasProvider);
      final p = await _ref
          .read(supervisorDataSourceProvider)
          .conversas(
            filtros.toQuery(limit: _tamanhoPagina, offset: state.itens.length),
          );
      if (minha != _geracao) return;
      final ids = state.itens.map((c) => c.id).toSet();
      state = state.copiar(
        itens: [
          ...state.itens,
          ...p.conversas.where((c) => !ids.contains(c.id)),
        ],
        total: p.total,
        carregandoMais: false,
      );
    } catch (e) {
      if (minha != _geracao) return;
      state = state.copiar(carregandoMais: false, erro: e);
    }
  }
}

final listaConversasProvider =
    StateNotifierProvider.autoDispose<
      ListaConversasNotifier,
      ListaConversasState
    >((ref) {
      // Mudou filtro -> novo notifier (recarrega do zero).
      ref.watch(filtrosConversasProvider);
      return ListaConversasNotifier(ref);
    });

/// Selecao multipla da lista (acoes em massa).
class SelecaoConversas {
  const SelecaoConversas({this.ativo = false, this.ids = const {}});
  final bool ativo;
  final Set<int> ids;
  int get total => ids.length;
}

class SelecaoConversasNotifier extends StateNotifier<SelecaoConversas> {
  SelecaoConversasNotifier() : super(const SelecaoConversas());
  void iniciar(int id) => state = SelecaoConversas(ativo: true, ids: {id});
  void alternar(int id) {
    final n = {...state.ids};
    if (!n.add(id)) n.remove(id);
    state = SelecaoConversas(ativo: true, ids: n);
  }

  void selecionar(Iterable<int> ids) =>
      state = SelecaoConversas(ativo: true, ids: ids.toSet());
  void cancelar() => state = const SelecaoConversas();
}

final selecaoConversasProvider =
    StateNotifierProvider.autoDispose<
      SelecaoConversasNotifier,
      SelecaoConversas
    >((ref) {
      // Mudou filtro: a selecao antiga nao vale mais (igual a web).
      ref.watch(filtrosConversasProvider);
      return SelecaoConversasNotifier();
    });
