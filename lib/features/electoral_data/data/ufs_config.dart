import 'package:latlong2/latlong.dart';

import 'mesorregioes_sp.dart';
import 'services/mesorregiao_colors.dart';
import 'uf_config.dart';
import 'ufs/ufs_geradas.dart';

export 'uf_config.dart';

const String ufPadrao = 'BA';

final Map<String, UFConfig> ufsConfig = {
  'BA': const UFConfig(
    sigla: 'BA',
    totalMunicipios: 417,
    nome: 'Bahia',
    assetPath: 'assets/geo/bahia-municipios.topo.json',
    center: LatLng(-13.0, -41.5),
    zoom: 5.5,
    nomes: MesorregiaoColors.nomes,
    cores: MesorregiaoColors.cores,
    keyOf: MesorregiaoColors.getMesorregiaoKey,
    fallbackKey: '2906',
  ),
  'SP': const UFConfig(
    sigla: 'SP',
    totalMunicipios: 645,
    nome: 'São Paulo',
    assetPath: 'assets/geo/sp-municipios.topo.json',
    center: LatLng(-22.3, -48.7),
    zoom: 5.9,
    nomes: MesorregioesSP.nomes,
    cores: MesorregioesSP.cores,
    keyOf: MesorregioesSP.getKey,
    fallbackKey: '3515',
  ),
  // As demais UFs vêm de tool/gerar_ufs.py (data/ufs/).
  ...ufsGeradas,
};

/// Config da UF. Para UF sem mapa embutido devolve [UFConfig.semMapa]
/// (`temMapa == false`): nunca desenha o mapa de outra UF.
UFConfig getUFConfig(String? uf) {
  final sigla = (uf ?? '').toUpperCase();
  return ufsConfig[sigla] ?? UFConfig.semMapa(sigla);
}

/// True se a UF tem mapa embutido no app.
bool ufDisponivel(String? uf) =>
    uf != null && ufsConfig.containsKey(uf.toUpperCase());
