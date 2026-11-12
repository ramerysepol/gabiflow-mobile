import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../data/emendas_datasource.dart';
import '../../data/models/painel_modelos.dart';

final emendasDataSourceProvider = Provider<EmendasDataSource>(
  (ref) => EmendasDataSource(ref.watch(apiClientProvider)),
);

/// Listas para filtros e formulários (responsáveis, anos, envelopes abertos).
final opcoesEmendasProvider = FutureProvider.autoDispose<OpcoesEmendas>(
  (ref) => ref.watch(emendasDataSourceProvider).opcoes(),
);

/// Filtros do Painel: ano (padrão: ano atual, como na web) e esfera.
class PainelFiltro {
  final int? ano;
  final String? esfera;
  const PainelFiltro({this.ano, this.esfera});

  PainelFiltro copyWith({Object? ano = _n, Object? esfera = _n}) =>
      PainelFiltro(
        ano: identical(ano, _n) ? this.ano : ano as int?,
        esfera: identical(esfera, _n) ? this.esfera : esfera as String?,
      );
}

const _n = Object();

final painelFiltroProvider = StateProvider.autoDispose<PainelFiltro>(
  (ref) => PainelFiltro(ano: DateTime.now().year),
);

final kpisEmendasProvider = FutureProvider.autoDispose<KpisEmendas>((ref) {
  final f = ref.watch(painelFiltroProvider);
  return ref
      .watch(emendasDataSourceProvider)
      .kpis(ano: f.ano, esfera: f.esfera);
});

final mapaEmendasProvider = FutureProvider.autoDispose<MapaEmendas>((ref) {
  final f = ref.watch(painelFiltroProvider);
  return ref.watch(emendasDataSourceProvider).mapa(ano: f.ano);
});

final radarEmendasProvider = FutureProvider.autoDispose<RadarResumo>((ref) {
  final f = ref.watch(painelFiltroProvider);
  return ref.watch(emendasDataSourceProvider).radar(ano: f.ano);
});
