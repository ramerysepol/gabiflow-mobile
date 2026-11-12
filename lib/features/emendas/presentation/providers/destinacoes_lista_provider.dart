import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/emendas_datasource.dart';
import '../../data/models/destinacao_modelos.dart';
import '../../domain/filtros_destinacao.dart';
import '../../domain/kanban_logica.dart';
import '../../domain/operacao_longa.dart';
import 'emendas_providers.dart';

class DestinacoesState {
  final List<DestinacaoResumo> items;
  final ContadoresDestinacoes contadores;
  final FiltrosDestinacao filtros;
  final bool kanban;
  final int total;
  final bool carregando;
  final bool carregandoMais;
  final String? erro;

  /// Kanban: total de cada coluna no servidor e colunas carregando mais.
  final Map<String, int> totaisColuna;
  final Set<String> colunasCarregando;

  const DestinacoesState({
    this.items = const [],
    this.contadores = const ContadoresDestinacoes(),
    this.filtros = const FiltrosDestinacao(),
    this.kanban = true,
    this.total = 0,
    this.carregando = true,
    this.carregandoMais = false,
    this.erro,
    this.totaisColuna = const {},
    this.colunasCarregando = const {},
  });

  bool get temMais => !kanban && items.length < total;

  DestinacoesState copyWith({
    List<DestinacaoResumo>? items,
    ContadoresDestinacoes? contadores,
    FiltrosDestinacao? filtros,
    bool? kanban,
    int? total,
    bool? carregando,
    bool? carregandoMais,
    String? Function()? erro,
    Map<String, int>? totaisColuna,
    Set<String>? colunasCarregando,
  }) => DestinacoesState(
    items: items ?? this.items,
    contadores: contadores ?? this.contadores,
    filtros: filtros ?? this.filtros,
    kanban: kanban ?? this.kanban,
    total: total ?? this.total,
    carregando: carregando ?? this.carregando,
    carregandoMais: carregandoMais ?? this.carregandoMais,
    erro: erro != null ? erro() : this.erro,
    totaisColuna: totaisColuna ?? this.totaisColuna,
    colunasCarregando: colunasCarregando ?? this.colunasCarregando,
  );
}

class DestinacoesNotifier extends StateNotifier<DestinacoesState> {
  DestinacoesNotifier(this._ds) : super(const DestinacoesState());

  final EmendasDataSource _ds;
  int _geracao = 0;
  Timer? _debounce;
  bool _iniciado = false;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  /// Primeira carga com os filtros vindos da rota (uma única vez).
  void iniciar(FiltrosDestinacao filtros) {
    if (_iniciado) return;
    _iniciado = true;
    state = state.copyWith(filtros: filtros);
    recarregar();
  }

  Future<void> recarregar({bool silencioso = false}) async {
    if (!mounted) return;
    final g = ++_geracao;
    if (!silencioso) {
      state = state.copyWith(carregando: true, erro: () => null);
    }
    final filtros = state.filtros.copyWith(pagina: 1);
    final kanban = state.kanban;
    try {
      if (kanban) {
        await _carregarKanban(g, filtros);
      } else {
        final r = await _ds.listar(filtros);
        if (g != _geracao || !mounted) return;
        state = state.copyWith(
          items: r.items,
          contadores: r.contadores,
          total: r.total,
          carregando: false,
          carregandoMais: false,
          erro: () => null,
          filtros: filtros,
          totaisColuna: const {},
        );
      }
    } catch (e) {
      if (g != _geracao || !mounted) return;
      state = state.copyWith(
        carregando: false,
        erro: () => mensagemErroEmenda(e),
      );
    }
  }

  /// Kanban: uma consulta por coluna (em paralelo), cada uma com a sua página.
  Future<void> _carregarKanban(int g, FiltrosDestinacao filtros) async {
    final colunas = colunasConsultadas(filtros.status);
    final respostas = await Future.wait([
      for (final s in colunas) _ds.listar(filtrosDaColuna(filtros, s, 1)),
    ]);
    if (g != _geracao || !mounted) return;
    state = state.copyWith(
      items: [for (final r in respostas) ...r.items],
      // Os contadores ignoram o filtro de status: servem a qualquer coluna.
      contadores: respostas.first.contadores,
      totaisColuna: {
        for (var i = 0; i < colunas.length; i++) colunas[i]: respostas[i].total,
      },
      total: respostas.fold<int>(0, (a, r) => a + r.total),
      carregando: false,
      carregandoMais: false,
      erro: () => null,
      filtros: filtros,
    );
  }

  /// Kanban: carrega a próxima página de UMA coluna.
  Future<void> carregarMaisColuna(String status) async {
    if (!mounted || !state.kanban) return;
    if (state.colunasCarregando.contains(status)) return;
    final carregados = state.items.where((d) => d.status == status).length;
    if (!colunaTemMais(carregados, state.totaisColuna[status] ?? 0)) return;
    final g = _geracao;
    state = state.copyWith(
      colunasCarregando: {...state.colunasCarregando, status},
    );
    try {
      final r = await _ds.listar(
        filtrosDaColuna(state.filtros, status, proximaPaginaColuna(carregados)),
      );
      if (g != _geracao || !mounted) return;
      final ja = {for (final d in state.items) d.id};
      state = state.copyWith(
        items: [...state.items, ...r.items.where((d) => !ja.contains(d.id))],
        totaisColuna: {...state.totaisColuna, status: r.total},
        colunasCarregando: {...state.colunasCarregando}..remove(status),
      );
    } catch (_) {
      if (g != _geracao || !mounted) return;
      state = state.copyWith(
        colunasCarregando: {...state.colunasCarregando}..remove(status),
      );
    }
  }

  Future<void> carregarMais() async {
    if (!mounted) return;
    if (state.carregando || state.carregandoMais || !state.temMais) return;
    final g = _geracao;
    final proxima = state.filtros.pagina + 1;
    state = state.copyWith(carregandoMais: true);
    try {
      final r = await _ds.listar(state.filtros.copyWith(pagina: proxima));
      if (g != _geracao || !mounted) return;
      state = state.copyWith(
        items: [...state.items, ...r.items],
        total: r.total,
        carregandoMais: false,
        filtros: state.filtros.copyWith(pagina: proxima),
      );
    } catch (_) {
      if (g != _geracao || !mounted) return;
      state = state.copyWith(carregandoMais: false);
    }
  }

  void aplicar(FiltrosDestinacao filtros) {
    state = state.copyWith(filtros: filtros.copyWith(pagina: 1));
    recarregar();
  }

  /// Busca com debounce de 350 ms.
  void buscar(String texto) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (texto.trim() == state.filtros.busca.trim()) return;
      aplicar(state.filtros.copyWith(busca: texto));
    });
  }

  void alternarStatus(String status) {
    // No Kanban, um contador filtra a lista (igual à web).
    state = state.copyWith(kanban: false);
    aplicar(state.filtros.alternarStatus(status));
  }

  /// Define o modo antes da primeira carga (links de contador/gráfico).
  void definirModoKanbanSemCarregar(bool kanban) {
    state = state.copyWith(kanban: kanban);
  }

  void definirModoKanban(bool kanban) {
    if (state.kanban == kanban) return;
    state = state.copyWith(kanban: kanban);
    recarregar();
  }
}

final destinacoesListaProvider =
    StateNotifierProvider.autoDispose<DestinacoesNotifier, DestinacoesState>(
      (ref) => DestinacoesNotifier(ref.watch(emendasDataSourceProvider)),
    );
