import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/legislativo_datasource.dart';
import '../../data/datasources/legislativo_http.dart';
import '../../data/models/alerta_painel_model.dart';
import '../../data/models/filtros.dart';
import '../../data/models/sessao_model.dart';
import '../../domain/paginacao_alertas.dart';
import 'legislativo_providers.dart';

// ── Detalhe da sessao + briefing ────────────────────────────────────────────

class SessaoDetalheNotifier
    extends AutoDisposeFamilyAsyncNotifier<SessaoDetalhe, int> {
  @override
  Future<SessaoDetalhe> build(int arg) =>
      ref.watch(legislativoDataSourceProvider).sessao(arg);

  LegislativoDataSource get _ds => ref.read(legislativoDataSourceProvider);

  Future<T> _viva<T>(Future<T> Function() f) async {
    final link = ref.keepAlive();
    try {
      return await f();
    } finally {
      link.close();
    }
  }

  void _aplicarBriefing(Briefing b) {
    final atual = state.valueOrNull;
    if (atual != null) state = AsyncData(atual.comBriefing(b));
  }

  /// Recarrega em silencio (mantem a tela; usado no polling do "gerando").
  Future<void> atualizar() async {
    try {
      state = AsyncData(await _ds.sessao(arg));
    } catch (_) {
      // Mantem o que ja esta na tela.
    }
  }

  Future<void> gerar({required bool forcar}) => _viva(
    () async => _aplicarBriefing(await _ds.gerarBriefing(arg, forcar: forcar)),
  );

  Future<void> editarItem(Map<String, dynamic> payload) => _viva(
    () async => _aplicarBriefing(await _ds.editarItemBriefing(arg, payload)),
  );

  Future<ResultadoEnvioBriefing> enviar() => _viva(() async {
    final r = await _ds.enviarBriefing(arg);
    await atualizar();
    return r;
  });
}

final sessaoDetalheProvider = AsyncNotifierProvider.autoDispose
    .family<SessaoDetalheNotifier, SessaoDetalhe, int>(
      SessaoDetalheNotifier.new,
    );

// ── Alertas ─────────────────────────────────────────────────────────────────

class ListaAlertasState {
  const ListaAlertasState({
    required this.filtros,
    this.items = const [],
    this.total = 0,
    this.naoLidos = 0,
    this.pagina = 0,
    this.carregando = true,
    this.carregandoMais = false,
    this.removidos = 0,
    this.erro,
  });

  final AlertaFiltros filtros;
  final List<Alerta> items;
  final int total;
  final int naoLidos;
  final int pagina;
  final bool carregando;
  final bool carregandoMais;

  /// Itens que saíram da lista localmente (marcados como lidos na aba filtrada)
  /// desde a última carga: deslocam a paginação do servidor.
  final int removidos;
  final String? erro;

  bool get temMais => items.length < total;

  ListaAlertasState copyWith({
    List<Alerta>? items,
    int? total,
    int? naoLidos,
    bool? carregandoMais,
    int? removidos,
  }) => ListaAlertasState(
    filtros: filtros,
    items: items ?? this.items,
    total: total ?? this.total,
    naoLidos: naoLidos ?? this.naoLidos,
    pagina: pagina,
    carregando: carregando,
    carregandoMais: carregandoMais ?? this.carregandoMais,
    removidos: removidos ?? this.removidos,
    erro: erro,
  );
}

class ListaAlertasNotifier
    extends AutoDisposeFamilyNotifier<ListaAlertasState, AlertaFiltros> {
  int _geracao = 0;

  @override
  ListaAlertasState build(AlertaFiltros arg) {
    Future.microtask(() => _carregar(arg));
    return ListaAlertasState(filtros: arg);
  }

  LegislativoDataSource get _ds => ref.read(legislativoDataSourceProvider);

  Future<void> recarregar() => _carregar(state.filtros);

  Future<void> aplicar(AlertaFiltros f) => _carregar(f);

  Future<void> _carregar(AlertaFiltros f) async {
    final g = ++_geracao;
    state = ListaAlertasState(
      filtros: f,
      items: state.items,
      total: state.total,
      naoLidos: state.naoLidos,
    );
    try {
      final r = await _ds.alertas(f);
      if (g != _geracao) return;
      state = ListaAlertasState(
        filtros: f,
        items: r.items,
        total: r.total,
        naoLidos: r.naoLidos,
        pagina: r.pagina,
        carregando: false,
      );
    } catch (e) {
      if (g != _geracao) return;
      state = ListaAlertasState(
        filtros: f,
        carregando: false,
        erro: mensagemDeErro(e),
      );
    }
  }

  Future<void> carregarMais() async {
    if (state.carregando || state.carregandoMais || !state.temMais) return;
    final g = _geracao;
    final s = state;
    state = s.copyWith(carregandoMais: true);
    try {
      final alvo = paginaParaCarregarMais(s.pagina, s.removidos);
      final r = await _ds.alertas(s.filtros, pagina: alvo);
      if (g != _geracao) return;
      state = ListaAlertasState(
        filtros: s.filtros,
        items: mesclarPorId(s.items, r.items, (a) => a.id),
        total: r.total,
        naoLidos: r.naoLidos,
        pagina: s.removidos > 0 ? s.pagina : r.pagina,
        carregando: false,
      );
    } catch (_) {
      if (g == _geracao) state = s.copyWith(carregandoMais: false);
    }
  }

  /// Marca na hora (otimista) e desfaz se o servidor recusar.
  Future<void> marcarLido(Alerta a, bool lido) async {
    if (a.lido == lido) return;
    final antes = state;
    final novos = [
      for (final x in state.items) x.id == a.id ? x.comLido(lido) : x,
    ];
    // Na aba "nao lidos" o item some da lista, como na web.
    final visiveis = switch (state.filtros.lido) {
      FiltroLido.naoLidos when lido =>
        novos.where((x) => x.id != a.id).toList(),
      FiltroLido.lidos when !lido => novos.where((x) => x.id != a.id).toList(),
      _ => novos,
    };
    state = state.copyWith(
      items: visiveis,
      total: visiveis.length == novos.length ? state.total : state.total - 1,
      removidos: state.removidos + (visiveis.length == novos.length ? 0 : 1),
      naoLidos: (state.naoLidos + (lido ? -1 : 1)).clamp(0, 1 << 30),
    );
    try {
      await _ds.marcarLido(a.id, lido);
      ref.invalidate(legislativoPainelProvider);
    } catch (_) {
      state = antes;
      rethrow;
    }
  }

  /// Devolve quantos alertas foram marcados.
  Future<int> lerTodos() async {
    final n = await _ds.lerTodos();
    ref.invalidate(legislativoPainelProvider);
    await _carregar(state.filtros);
    return n;
  }
}

final listaAlertasProvider = NotifierProvider.autoDispose
    .family<ListaAlertasNotifier, ListaAlertasState, AlertaFiltros>(
      ListaAlertasNotifier.new,
    );
