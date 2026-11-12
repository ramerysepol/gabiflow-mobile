import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/api_providers.dart';
import '../../data/datasources/municipe_ferramentas_datasource.dart';
import '../../data/models/constituent_filters.dart';
import 'constituent_provider.dart';
import '../../domain/estatisticas_local.dart';
import '../../domain/etiquetas_modelo.dart';

final municipeFerramentasProvider = Provider<MunicipeFerramentasDataSource>(
  (ref) => MunicipeFerramentasDataSource(ref.watch(apiClientProvider)),
);

final filtrosSalvosProvider = FutureProvider.autoDispose<List<FiltroSalvo>>(
  (ref) => ref.watch(municipeFerramentasProvider).listarFiltrosSalvos(),
);

final modelosEtiquetaProvider =
    FutureProvider.autoDispose<List<ModeloEtiqueta>>(
      (ref) => ref.watch(municipeFerramentasProvider).modelosEtiqueta(),
    );

/// Chave: (estado, cidade). Nulos = nível acima.
typedef LocalEstatistica = ({String? estado, String? cidade});

final estatisticasLocalProvider = FutureProvider.autoDispose
    .family<EstatisticaLocal, LocalEstatistica>(
      (ref, l) => ref
          .watch(municipeFerramentasProvider)
          .estatisticas(estado: l.estado, cidade: l.cidade),
    );

/// Quantidade de munícipes por nível de apoio (nulo = todos) e voluntários.
typedef ContagemChave = ({String? nivel, bool voluntarios});

final contagemMunicipesProvider = FutureProvider.autoDispose
    .family<int, ContagemChave>((ref, c) async {
      final r = await ref
          .watch(constituentDataSourceProvider)
          .getConstituents(
            limit: 1,
            filters: ConstituentFilters(
              nivelApoio: c.nivel,
              voluntarios: c.voluntarios,
            ),
          );
      return r.total;
    });
