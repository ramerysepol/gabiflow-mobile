import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/demanda_filtros.dart';
import 'demanda_providers.dart';

class FiltrosSalvosState {
  final List<FiltroSalvo> itens;
  final bool carregando;
  final String? erro;

  const FiltrosSalvosState({
    this.itens = const [],
    this.carregando = true,
    this.erro,
  });

  FiltroSalvo? get padrao {
    for (final f in itens) {
      if (f.padrao) return f;
    }
    return null;
  }
}

class FiltrosSalvosNotifier extends StateNotifier<FiltrosSalvosState> {
  FiltrosSalvosNotifier(this._ref) : super(const FiltrosSalvosState()) {
    carregar();
  }

  final Ref _ref;

  /// A Mesa aplica o filtro padrão uma única vez por sessão.
  bool padraoAplicado = false;

  Future<void> carregar() async {
    try {
      final l = await _ref.read(demandaDataSourceProvider).filtrosSalvos();
      if (mounted) state = FiltrosSalvosState(itens: l, carregando: false);
    } catch (e) {
      // Falha não bloqueia a Mesa: apenas esconde a linha de filtros salvos.
      if (mounted) {
        state = FiltrosSalvosState(carregando: false, erro: e.toString());
      }
    }
  }

  Future<void> salvar(
    String nome,
    DemandaFiltros filtros, {
    bool padrao = false,
  }) async {
    final l = await _ref
        .read(demandaDataSourceProvider)
        .salvarFiltro(nome, filtros, padrao: padrao);
    if (mounted) state = FiltrosSalvosState(itens: l, carregando: false);
  }

  Future<void> remover(int id) async {
    final l = await _ref.read(demandaDataSourceProvider).removerFiltro(id);
    if (mounted) state = FiltrosSalvosState(itens: l, carregando: false);
  }
}

final filtrosSalvosProvider =
    StateNotifierProvider<FiltrosSalvosNotifier, FiltrosSalvosState>(
      (ref) => FiltrosSalvosNotifier(ref),
    );
