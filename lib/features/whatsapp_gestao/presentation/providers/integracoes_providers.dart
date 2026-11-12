import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../data/gestao_http.dart';
import '../../data/integracoes_datasource.dart';
import '../../domain/integracoes_logica.dart';

final integracoesDataSourceProvider = Provider<IntegracoesDataSource>(
  (ref) => IntegracoesDataSource(GestaoHttp(ref.watch(apiClientProvider))),
);

final chavesApiProvider = FutureProvider.autoDispose<List<ChaveApi>>(
  (ref) => ref.watch(integracoesDataSourceProvider).chaves(),
);

final numerosMetaProvider = FutureProvider.autoDispose<List<NumeroMeta>>(
  (ref) => ref.watch(integracoesDataSourceProvider).numerosMeta(),
);

final statusZapiProvider = FutureProvider.autoDispose<StatusZapi>(
  (ref) => ref.watch(integracoesDataSourceProvider).statusZapi(),
);
