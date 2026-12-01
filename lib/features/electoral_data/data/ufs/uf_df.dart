// GERADO por tool/gerar_ufs.py a partir de ~/.gabiflow-tse/mapas — não editar à mão.
// ignore_for_file: lines_longer_than_80_chars
import 'dart:ui' show Color;

import 'package:latlong2/latlong.dart';

import '../uf_config.dart';

/// Distrito Federal (1 municípios, 1 mesorregiões).
const UFConfig ufDF = UFConfig(
  sigla: 'DF',
  nome: 'Distrito Federal',
  totalMunicipios: 1,
  assetPath: 'assets/geo/df-municipios.topo.json',
  center: LatLng(-15.8, -47.8),
  zoom: 9.1,
  nomes: _nomesDF,
  cores: _coresDF,
  keyOf: _chaveDF,
  fallbackKey: '5301',
  codigos: _codigosDF,
);

String _chaveDF(String codigoIbge) =>
    _codigosDF[codigoIbge] ?? '5301';

const Map<String, String> _nomesDF = {
  '5301': 'Distrito Federal',
};

const Map<String, Color> _coresDF = {
  '5301': Color(0xFF00897B),
};

/// código IBGE (7 dígitos) -> chave da mesorregião
const Map<String, String> _codigosDF = {
  '5300108': '5301',
};
