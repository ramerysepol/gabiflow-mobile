import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/auditoria_models.dart';
import 'supervisor_providers.dart';

class FiltrosAuditoria {
  const FiltrosAuditoria({this.acao, this.de, this.ate});
  final String? acao;
  final DateTime? de;
  final DateTime? ate;

  @override
  bool operator ==(Object other) =>
      other is FiltrosAuditoria &&
      other.acao == acao &&
      other.de == de &&
      other.ate == ate;
  @override
  int get hashCode => Object.hash(acao, de, ate);
}

final filtrosAuditoriaProvider = StateProvider.autoDispose<FiltrosAuditoria>(
  (ref) => const FiltrosAuditoria(),
);

class AuditoriaState {
  const AuditoriaState({
    this.itens = const [],
    this.total = 0,
    this.carregando = true,
    this.carregandoMais = false,
    this.erro,
  });
  final List<AcaoAuditada> itens;
  final int total;
  final bool carregando;
  final bool carregandoMais;
  final Object? erro;
  bool get temMais => itens.length < total;
}

class AuditoriaNotifier extends StateNotifier<AuditoriaState> {
  AuditoriaNotifier(this._ref) : super(const AuditoriaState()) {
    recarregar();
  }
  final Ref _ref;
  static const _pagina = 25;

  Future<void> recarregar() async {
    state = const AuditoriaState();
    await _buscar(0);
  }

  Future<void> carregarMais() async {
    if (state.carregando || state.carregandoMais || !state.temMais) return;
    state = AuditoriaState(
      itens: state.itens,
      total: state.total,
      carregando: false,
      carregandoMais: true,
    );
    await _buscar(state.itens.length);
  }

  Future<void> _buscar(int desloc) async {
    final f = _ref.read(filtrosAuditoriaProvider);
    try {
      final p = await _ref
          .read(supervisorDataSourceProvider)
          .auditoria(
            acao: f.acao,
            de: f.de,
            ate: f.ate,
            limite: _pagina,
            deslocamento: desloc,
          );
      state = AuditoriaState(
        itens: desloc == 0 ? p.acoes : [...state.itens, ...p.acoes],
        total: p.total,
        carregando: false,
      );
    } catch (e) {
      state = AuditoriaState(
        itens: state.itens,
        total: state.total,
        carregando: false,
        erro: e,
      );
    }
  }
}

final auditoriaProvider =
    StateNotifierProvider.autoDispose<AuditoriaNotifier, AuditoriaState>((ref) {
      ref.watch(filtrosAuditoriaProvider);
      return AuditoriaNotifier(ref);
    });
