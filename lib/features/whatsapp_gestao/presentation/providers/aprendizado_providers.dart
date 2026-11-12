import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../data/aprendizado_datasource.dart';
import '../../data/gestao_http.dart';
import '../../domain/aprendizado_logica.dart';

final aprendizadoDataSourceProvider = Provider<AprendizadoDataSource>(
  (ref) => AprendizadoDataSource(GestaoHttp(ref.watch(apiClientProvider))),
);

typedef PainelIa = ({
  IndicadoresIa? indicadores,
  List<RascunhoConhecimento> rascunhos,
  List<ClusterPerguntas> clusters,
  List<MelhoriaSugerida> melhorias,
  Object? erro,
});

/// As 4 chamadas da web em paralelo; cada bloco falha sem derrubar os outros.
final painelIaProvider = FutureProvider.autoDispose<PainelIa>((ref) async {
  final ds = ref.watch(aprendizadoDataSourceProvider);
  Object? erro;
  Future<T?> seguro<T>(Future<T> f) async {
    try {
      return await f;
    } catch (e) {
      erro ??= e;
      return null;
    }
  }

  final r = await Future.wait<Object?>([
    seguro(ds.indicadores()),
    seguro(ds.rascunhos()),
    seguro(ds.clusters()),
    seguro(ds.melhorias()),
  ]);
  final ind = r[0] as IndicadoresIa?;
  if (ind == null && r[1] == null && r[2] == null && r[3] == null) throw erro!;
  return (
    indicadores: ind,
    rascunhos: (r[1] as List<RascunhoConhecimento>?) ?? const [],
    clusters: (r[2] as List<ClusterPerguntas>?) ?? const [],
    melhorias: (r[3] as List<MelhoriaSugerida>?) ?? const [],
    erro: erro,
  );
});

/// null enquanto carrega; erro vira AsyncError (cartao mostra mensagem).
final botAtivoProvider = FutureProvider.autoDispose<bool>(
  (ref) => ref.watch(aprendizadoDataSourceProvider).botAtivo(),
);
