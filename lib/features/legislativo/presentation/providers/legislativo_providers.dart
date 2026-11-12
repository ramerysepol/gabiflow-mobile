import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../data/datasources/gestao_datasource.dart';
import '../../data/datasources/legislativo_datasource.dart';
import '../../data/models/alerta_painel_model.dart';
import '../../data/models/detalhe_model.dart';
import '../../data/models/sessao_model.dart';

final legislativoDataSourceProvider = Provider<LegislativoDataSource>(
  (ref) => LegislativoDataSource(ref.watch(apiClientProvider)),
);

/// Painel (KPIs, ultimas tramitacoes, proximas sessoes, status da sync).
final legislativoPainelProvider = FutureProvider.autoDispose<PainelLegislativo>(
  (ref) => ref.watch(legislativoDataSourceProvider).painel(),
);

/// Monitorados para o filtro da lista de proposicoes (so leitura).
final monitoradosFiltroProvider =
    FutureProvider.autoDispose<List<MonitoradoResumo>>(
      (ref) => ref.watch(legislativoDataSourceProvider).monitorados(),
    );

typedef PeriodoParams = ({String de, String ate});

/// Sessoes do periodo.
final sessoesPeriodoProvider = FutureProvider.autoDispose
    .family<List<SessaoResumo>, PeriodoParams>(
      (ref, p) => ref
          .watch(legislativoDataSourceProvider)
          .sessoes(de: p.de, ate: p.ate),
    );

/// Fase B: cadastros, monitorados, Casa e configuracao.
final gestaoDataSourceProvider = Provider<GestaoDataSource>(
  (ref) => GestaoDataSource(ref.watch(apiClientProvider)),
);
