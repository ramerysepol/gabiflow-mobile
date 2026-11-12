import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../data/emendas_envelopes_datasource.dart';
import '../../data/emendas_extras_datasource.dart';
import '../../data/models/config_modelos.dart';
import '../../data/models/envelope_modelos.dart';
import '../../data/models/radar_completo_modelos.dart';
import '../../domain/filtros_emenda.dart';

final emendasEnvelopesDsProvider = Provider<EmendasEnvelopesDataSource>(
  (ref) => EmendasEnvelopesDataSource(ref.watch(apiClientProvider)),
);

final emendasExtrasDsProvider = Provider<EmendasExtrasDataSource>(
  (ref) => EmendasExtrasDataSource(ref.watch(apiClientProvider)),
);

/// Filtros da lista de emendas (a busca é aplicada já com debounce na tela).
final filtrosEmendaProvider = StateProvider.autoDispose<FiltrosEmenda>(
  (ref) => const FiltrosEmenda(),
);

final listaEmendasProvider = FutureProvider.autoDispose<ListaEmendasResultado>((
  ref,
) {
  final f = ref.watch(filtrosEmendaProvider);
  return ref.watch(emendasEnvelopesDsProvider).listar(f);
});

final emendaDetalheProvider = FutureProvider.autoDispose
    .family<EmendaDetalhe, int>(
      (ref, id) => ref.watch(emendasEnvelopesDsProvider).obter(id),
    );

/// Radar completo (com IA: pode levar até 2 minutos). Chave = ano das emendas.
final radarCompletoProvider = FutureProvider.autoDispose
    .family<RadarCompleto, int?>(
      (ref, ano) => ref.watch(emendasExtrasDsProvider).radarCompleto(ano: ano),
    );

final configEmendasProvider = FutureProvider.autoDispose<ConfigEmendas>(
  (ref) => ref.watch(emendasExtrasDsProvider).config(),
);

final importacoesEmendasProvider =
    FutureProvider.autoDispose<List<ImportacaoEmendas>>(
      (ref) => ref.watch(emendasExtrasDsProvider).importacoes(),
    );
