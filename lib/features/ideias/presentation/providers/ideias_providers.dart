import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../data/ideias_datasource.dart';
import '../../data/models/ideia.dart';
import '../../domain/ideia_filtros.dart';
import '../../domain/lista_paginada.dart';

final ideiasDataSourceProvider = Provider<IdeiasDataSource>(
  (ref) => IdeiasDataSource(ref.watch(apiClientProvider)),
);

/// Filtros da tela Ideias (status vai ao servidor; busca é local, como na web).
final filtrosIdeiasProvider = StateProvider.autoDispose<FiltrosIdeia>(
  (_) => const FiltrosIdeia(),
);

/// Filtros da tela Proposições (tudo local, sobre as 100 ideias carregadas).
final filtrosProposicoesProvider = StateProvider.autoDispose<FiltrosIdeia>(
  (_) => const FiltrosIdeia(),
);

/// Lista de ideias por status ('todos' = sem filtro no servidor), paginada.
class IdeiasListaNotifier
    extends AutoDisposeFamilyAsyncNotifier<ListaPaginada<Ideia>, String> {
  bool _carregando = false;

  @override
  Future<ListaPaginada<Ideia>> build(String arg) async {
    final pagina = await ref
        .watch(ideiasDataSourceProvider)
        .listar(status: arg);
    return ListaPaginada.primeira(pagina, IdeiasDataSource.limitePagina);
  }

  /// Busca a próxima página; em falha mantém o que há (tentar de novo rolando).
  Future<void> carregarMais() async {
    final atual = state.valueOrNull;
    if (atual == null || atual.fim || _carregando) return;
    _carregando = true;
    try {
      final pagina = await ref
          .read(ideiasDataSourceProvider)
          .listar(status: arg, page: atual.proxima);
      state = AsyncData(
        atual.anexar(pagina, IdeiasDataSource.limitePagina, (i) => i.id),
      );
    } catch (_) {
      // mantém a lista atual
    } finally {
      _carregando = false;
    }
  }
}

final ideiasListaProvider = AsyncNotifierProvider.autoDispose
    .family<IdeiasListaNotifier, ListaPaginada<Ideia>, String>(
      IdeiasListaNotifier.new,
    );

final ideiaDetalheProvider = FutureProvider.autoDispose
    .family<IdeiaDetalhe, int>(
      (ref, id) => ref.watch(ideiasDataSourceProvider).detalhe(id),
    );

/// Atualiza as listas e o detalhe depois de qualquer alteração.
void invalidarIdeias(WidgetRef ref, {int? id}) {
  ref.invalidate(ideiasListaProvider);
  if (id != null) ref.invalidate(ideiaDetalheProvider(id));
}
