import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/friendly_error.dart';
import '../../../../core/providers/api_providers.dart';
import '../../data/datasources/demanda_painel_datasource.dart';
import '../../data/models/demanda_kpis_model.dart';
import '../../data/models/demanda_model.dart';
import '../../domain/kanban_logica.dart';

final demandaPainelDataSourceProvider = Provider<DemandaPainelDataSource>(
  (ref) => DemandaPainelDataSource(ref.watch(apiClientProvider)),
);

// ── Kanban ──────────────────────────────────────────────────────────────────

class KanbanState {
  final Map<String, List<DemandaResumo>> colunas;
  final Map<String, int> totais;
  final bool carregando;
  final String? erro;

  const KanbanState({
    this.colunas = const {},
    this.totais = const {},
    this.carregando = true,
    this.erro,
  });

  KanbanState copyWith({
    Map<String, List<DemandaResumo>>? colunas,
    Map<String, int>? totais,
    bool? carregando,
    String? Function()? erro,
  }) => KanbanState(
    colunas: colunas ?? this.colunas,
    totais: totais ?? this.totais,
    carregando: carregando ?? this.carregando,
    erro: erro != null ? erro() : this.erro,
  );
}

class KanbanNotifier extends AutoDisposeNotifier<KanbanState> {
  @override
  KanbanState build() {
    Future.microtask(carregar);
    return const KanbanState();
  }

  DemandaPainelDataSource get _ds => ref.read(demandaPainelDataSourceProvider);

  Future<void> carregar() async {
    state = state.copyWith(carregando: true, erro: () => null);
    try {
      final r = await _ds.listarPorStatus(porStatus: 30);
      state = KanbanState(
        colunas: agruparPorStatus(r.items),
        totais: r.contadores.porStatus,
        carregando: false,
      );
    } catch (e) {
      state = state.copyWith(
        carregando: false,
        erro: () => mensagemAmigavel(e),
      );
    }
  }

  /// Atualização otimista; em erro volta ao estado anterior e relança.
  Future<void> mover(
    DemandaResumo d,
    String para, {
    bool avisar = false,
    String? mensagem,
  }) async {
    final antes = state;
    state = state.copyWith(
      colunas: moverNaColuna(state.colunas, d.id, para),
      totais: moverContador(state.totais, d.status, para),
    );
    try {
      await _ds.mudarStatus(d.id, para, avisar: avisar, mensagem: mensagem);
    } catch (e) {
      state = antes;
      rethrow;
    }
  }

  Future<String> previa(int id, String status) => _ds.previaRetorno(id, status);
}

final kanbanProvider =
    NotifierProvider.autoDispose<KanbanNotifier, KanbanState>(
      KanbanNotifier.new,
    );

// ── Painel ──────────────────────────────────────────────────────────────────

typedef PainelParams = ({PeriodoKpis periodo, String? area});

final painelKpisProvider = FutureProvider.autoDispose
    .family<DemandaKpis, PainelParams>((ref, p) {
      return ref
          .watch(demandaPainelDataSourceProvider)
          .kpis(periodo: p.periodo.valor, area: p.area);
    });
