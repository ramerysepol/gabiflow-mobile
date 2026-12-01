// GERADO por tool/gerar_ufs.py a partir de ~/.gabiflow-tse/mapas — não editar à mão.
// ignore_for_file: lines_longer_than_80_chars
import 'dart:ui' show Color;

import 'package:latlong2/latlong.dart';

import '../uf_config.dart';

/// Acre (22 municípios, 2 mesorregiões).
const UFConfig ufAC = UFConfig(
  sigla: 'AC',
  nome: 'Acre',
  totalMunicipios: 22,
  assetPath: 'assets/geo/ac-municipios.topo.json',
  center: LatLng(-9.1, -70.3),
  zoom: 6.2,
  nomes: _nomesAC,
  cores: _coresAC,
  keyOf: _chaveAC,
  fallbackKey: '1202',
  codigos: _codigosAC,
);

String _chaveAC(String codigoIbge) =>
    _codigosAC[codigoIbge] ?? '1202';

const Map<String, String> _nomesAC = {
  '1201': 'Vale do Juruá',
  '1202': 'Vale do Acre',
};

const Map<String, Color> _coresAC = {
  '1201': Color(0xFF00897B),
  '1202': Color(0xFF1976D2),
};

/// código IBGE (7 dígitos) -> chave da mesorregião
const Map<String, String> _codigosAC = {
  '1200203': '1201', '1200302': '1201', '1200328': '1201',
  '1200336': '1201', '1200351': '1201', '1200393': '1201',
  '1200427': '1201', '1200609': '1201', '1200013': '1202',
  '1200054': '1202', '1200104': '1202', '1200138': '1202',
  '1200179': '1202', '1200252': '1202', '1200344': '1202',
  '1200385': '1202', '1200401': '1202', '1200435': '1202',
  '1200450': '1202', '1200500': '1202', '1200708': '1202',
  '1200807': '1202',
};
