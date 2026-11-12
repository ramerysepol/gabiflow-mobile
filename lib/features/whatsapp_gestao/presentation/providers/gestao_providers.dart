import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../data/gestao_datasource.dart';
import '../../data/gestao_http.dart';
import '../../data/models/campanha_models.dart';
import '../../data/models/estatisticas_models.dart';
import '../../data/models/gastos_models.dart';
import '../../domain/formatacao_gestao.dart';

final gestaoDataSourceProvider = Provider<GestaoDataSource>(
  (ref) => GestaoDataSource(GestaoHttp(ref.watch(apiClientProvider))),
);

final resumoHubProvider = FutureProvider.autoDispose<ResumoHub>(
  (ref) => ref.watch(gestaoDataSourceProvider).resumoHub(),
);

final templatesAprovadosProvider =
    FutureProvider.autoDispose<List<TemplateCampanha>>(
      (ref) => ref.watch(gestaoDataSourceProvider).templatesAprovados(),
    );

/// Status do filtro da lista (null = todas).
final filtroStatusCampanhaProvider = StateProvider.autoDispose<String?>(
  (ref) => null,
);

/// Quantas campanhas buscar (cresce de 30 em 30 no "carregar mais").
final limiteCampanhasProvider = StateProvider.autoDispose<int>((ref) => 30);

final campanhasProvider = FutureProvider.autoDispose<PaginaCampanhas>((ref) {
  final status = ref.watch(filtroStatusCampanhaProvider);
  final limite = ref.watch(limiteCampanhasProvider);
  return ref
      .watch(gestaoDataSourceProvider)
      .campanhas(status: status, limite: limite);
});

final detalheCampanhaProvider = FutureProvider.autoDispose
    .family<DetalheCampanha, int>(
      (ref, id) =>
          ref.watch(gestaoDataSourceProvider).detalhe(id, logsLimite: 0),
    );

final estatisticasProvider = FutureProvider.autoDispose
    .family<Estatisticas, PeriodoEstatisticas>(
      (ref, p) => ref.watch(gestaoDataSourceProvider).estatisticas(p.chave),
    );

final relatorioUsoProvider = FutureProvider.autoDispose
    .family<RelatorioUso, int>(
      (ref, dias) => ref.watch(gestaoDataSourceProvider).relatorioUso(dias),
    );

final gastosMetaProvider = FutureProvider.autoDispose
    .family<GastosMeta, IntervaloGastos>(
      (ref, i) => ref
          .watch(gestaoDataSourceProvider)
          .gastos(dataIso(i.inicio), dataIso(i.fim)),
    );

/// Null = conta Meta apta para campanhas; senao o motivo.
final elegibilidadeMetaProvider = FutureProvider.autoDispose<String?>(
  (ref) => ref.watch(gestaoDataSourceProvider).verificarMeta(),
);
