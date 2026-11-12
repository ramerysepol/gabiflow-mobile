import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/api_providers.dart';
import '../../data/datasources/emenda_demanda_datasource.dart';
import '../../data/models/emenda_destinacao_model.dart';

final emendaDemandaDataSourceProvider = Provider<EmendaDemandaDataSource>(
  (ref) => EmendaDemandaDataSource(ref.watch(apiClientProvider)),
);

final emendaOpcoesProvider = FutureProvider.autoDispose<EmendaOpcoes>(
  (ref) => ref.watch(emendaDemandaDataSourceProvider).opcoes(),
);

final destinacoesDaDemandaProvider = FutureProvider.autoDispose
    .family<List<EmendaDestinacao>, int>(
      (ref, demandaId) => ref
          .watch(emendaDemandaDataSourceProvider)
          .destinacoesDaDemanda(demandaId),
    );
