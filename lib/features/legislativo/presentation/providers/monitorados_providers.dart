import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/legislativo_http.dart';
import '../../data/models/alerta_painel_model.dart';
import '../../data/models/monitorado_model.dart';
import '../../data/models/proposicao_model.dart';
import '../../domain/monitorados_logica.dart';
import 'legislativo_providers.dart';

/// Monitorados completos (aba "Parlamentares e temas").
final monitoradosProvider = FutureProvider.autoDispose<List<Monitorado>>(
  (ref) => ref.watch(gestaoDataSourceProvider).monitorados(),
);

/// Atualiza as listas que dependem dos monitorados (aba e filtro das proposicoes).
void atualizarMonitorados(WidgetRef ref) {
  ref.invalidate(monitoradosProvider);
  ref.invalidate(monitoradosFiltroProvider);
}

// ── Proposicoes de um monitorado (paginado) ────────────────────────────────

class ProposicoesMonitoradoState {
  const ProposicoesMonitoradoState({
    required this.monitorado,
    required this.items,
    required this.total,
    required this.pagina,
    this.carregandoMais = false,
    this.erroMais,
  });
  final Monitorado monitorado;
  final List<Proposicao> items;
  final int total;
  final int pagina;
  final bool carregandoMais;
  final String? erroMais;
  bool get temMais => items.length < total;
}

class ProposicoesMonitoradoNotifier
    extends AutoDisposeFamilyAsyncNotifier<ProposicoesMonitoradoState, int> {
  static const _limite = 20;

  @override
  Future<ProposicoesMonitoradoState> build(int arg) async {
    final r = await ref
        .watch(gestaoDataSourceProvider)
        .proposicoesDoMonitorado(arg, limite: _limite);
    return ProposicoesMonitoradoState(
      monitorado: r.monitorado,
      items: r.items,
      total: r.total,
      pagina: r.pagina,
    );
  }

  Future<void> carregarMais() async {
    final s = state.valueOrNull;
    if (s == null || s.carregandoMais || !s.temMais) return;
    state = AsyncData(_copia(s, carregandoMais: true));
    try {
      final r = await ref
          .read(gestaoDataSourceProvider)
          .proposicoesDoMonitorado(arg, pagina: s.pagina + 1, limite: _limite);
      state = AsyncData(
        ProposicoesMonitoradoState(
          monitorado: r.monitorado,
          items: [...s.items, ...r.items],
          total: r.total,
          pagina: r.pagina,
        ),
      );
    } catch (e) {
      state = AsyncData(_copia(s, erroMais: mensagemDeErro(e)));
    }
  }

  ProposicoesMonitoradoState _copia(
    ProposicoesMonitoradoState s, {
    bool carregandoMais = false,
    String? erroMais,
  }) => ProposicoesMonitoradoState(
    monitorado: s.monitorado,
    items: s.items,
    total: s.total,
    pagina: s.pagina,
    carregandoMais: carregandoMais,
    erroMais: erroMais,
  );
}

final proposicoesMonitoradoProvider = AsyncNotifierProvider.autoDispose
    .family<ProposicoesMonitoradoNotifier, ProposicoesMonitoradoState, int>(
      ProposicoesMonitoradoNotifier.new,
    );

// ── Emendas para a base (paginado, com filtros) ────────────────────────────

class EmendasState {
  const EmendasState({
    required this.items,
    required this.total,
    required this.pagina,
    required this.totaisPorAutor,
    required this.anos,
    this.ultimaSyncEm,
    this.carregandoMais = false,
    this.erroMais,
  });
  final List<EmendaTerceiro> items;
  final int total;
  final int pagina;
  final List<TotalPorAutor> totaisPorAutor;
  final List<int> anos;
  final DateTime? ultimaSyncEm;
  final bool carregandoMais;
  final String? erroMais;
  bool get temMais => items.length < total;

  EmendasState copia({bool carregandoMais = false, String? erroMais}) =>
      EmendasState(
        items: items,
        total: total,
        pagina: pagina,
        totaisPorAutor: totaisPorAutor,
        anos: anos,
        ultimaSyncEm: ultimaSyncEm,
        carregandoMais: carregandoMais,
        erroMais: erroMais,
      );
}

class EmendasNotifier
    extends AutoDisposeFamilyAsyncNotifier<EmendasState, FiltrosEmendas> {
  static const _limite = 25;

  @override
  Future<EmendasState> build(FiltrosEmendas arg) async {
    final r = await ref
        .watch(gestaoDataSourceProvider)
        .emendasTerceiros(arg.toQuery(limite: _limite));
    return EmendasState(
      items: r.items,
      total: r.total,
      pagina: r.pagina,
      totaisPorAutor: r.totaisPorAutor,
      anos: r.anos,
      ultimaSyncEm: r.ultimaSyncEm,
    );
  }

  Future<void> carregarMais() async {
    final s = state.valueOrNull;
    if (s == null || s.carregandoMais || !s.temMais) return;
    state = AsyncData(s.copia(carregandoMais: true));
    try {
      final r = await ref
          .read(gestaoDataSourceProvider)
          .emendasTerceiros(arg.toQuery(pagina: s.pagina + 1, limite: _limite));
      state = AsyncData(
        EmendasState(
          items: [...s.items, ...r.items],
          total: r.total,
          pagina: r.pagina,
          totaisPorAutor: s.totaisPorAutor,
          anos: s.anos,
          ultimaSyncEm: s.ultimaSyncEm,
        ),
      );
    } catch (e) {
      state = AsyncData(s.copia(erroMais: mensagemDeErro(e)));
    }
  }
}

final emendasProvider = AsyncNotifierProvider.autoDispose
    .family<EmendasNotifier, EmendasState, FiltrosEmendas>(EmendasNotifier.new);
