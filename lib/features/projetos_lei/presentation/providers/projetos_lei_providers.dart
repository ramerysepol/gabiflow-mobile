import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../data/projeto_lei_models.dart';
import '../../data/projetos_lei_datasource.dart';
import '../../../ideias/domain/lista_paginada.dart';
import '../../domain/filtro_lista.dart';
import '../../domain/paginacao_servidor.dart';
import '../../domain/tipo_proposicao.dart';
import '../../domain/tramitacao_oficial.dart';

final projetosLeiDataSourceProvider = Provider<ProjetosLeiDataSource>(
  (ref) => ProjetosLeiDataSource(ref.watch(apiClientProvider)),
);

/// Filtro de status ('' = todos), aplicado no servidor.
final filtroStatusProjetoProvider = StateProvider<String>((_) => '');
final filtroTipoProjetoProvider = StateProvider<FiltroTipoProjeto>(
  (_) => FiltroTipoProjeto.todos,
);
final buscaProjetoProvider = StateProvider<String>((_) => '');

/// Lista paginada (rolagem infinita) do filtro de status atual.
class ListaProjetosNotifier
    extends AutoDisposeAsyncNotifier<ListaPaginada<ProjetoLeiResumo>> {
  bool _carregando = false;

  String? get _status {
    final s = ref.read(filtroStatusProjetoProvider);
    return s.isEmpty ? null : s;
  }

  @override
  Future<ListaPaginada<ProjetoLeiResumo>> build() async {
    ref.watch(filtroStatusProjetoProvider);
    final r = await ref
        .read(projetosLeiDataSourceProvider)
        .listarPagina(status: _status);
    return primeiraPaginaProjetos(
      r.itens,
      r.paginacao,
      ProjetosLeiDataSource.limitePagina,
    );
  }

  /// Próxima página; para sozinha quando vier repetida ou curta.
  Future<void> carregarMais() async {
    final atual = state.valueOrNull;
    if (atual == null || atual.fim || _carregando) return;
    _carregando = true;
    try {
      final r = await ref
          .read(projetosLeiDataSourceProvider)
          .listarPagina(status: _status, page: atual.proxima);
      state = AsyncData(
        anexarPaginaProjetos(
          atual,
          r.itens,
          r.paginacao,
          ProjetosLeiDataSource.limitePagina,
          (p) => p.id,
        ),
      );
    } catch (_) {
      // mantém a lista; rolar de novo tenta outra vez
    } finally {
      _carregando = false;
    }
  }
}

final listaProjetosProvider =
    AsyncNotifierProvider.autoDispose<
      ListaProjetosNotifier,
      ListaPaginada<ProjetoLeiResumo>
    >(ListaProjetosNotifier.new);

/// Lista ja filtrada por busca e tipo (so os dados; carregamento/erro vem de
/// [listaProjetosProvider]).
final projetosVisiveisProvider = Provider.autoDispose<List<ProjetoLeiResumo>>((
  ref,
) {
  final todos = ref.watch(listaProjetosProvider).valueOrNull?.itens ?? const [];
  return filtrarProjetos(
    todos,
    busca: ref.watch(buscaProjetoProvider),
    tipo: ref.watch(filtroTipoProjetoProvider),
  );
});

final projetoDetalheProvider = FutureProvider.autoDispose
    .family<ProjetoLeiDetalhe, int>(
      (ref, id) => ref.watch(projetosLeiDataSourceProvider).detalhe(id),
    );

final revisoesProjetoProvider = FutureProvider.autoDispose
    .family<List<RevisaoProjeto>, int>(
      (ref, id) => ref.watch(projetosLeiDataSourceProvider).revisoes(id),
    );

final tramitacaoOficialProvider = FutureProvider.autoDispose
    .family<TramitacaoOficial, int>(
      (ref, id) =>
          ref.watch(projetosLeiDataSourceProvider).tramitacaoOficial(id),
    );
