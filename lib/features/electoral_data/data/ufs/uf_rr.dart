// GERADO por tool/gerar_ufs.py a partir de ~/.gabiflow-tse/mapas — não editar à mão.
// ignore_for_file: lines_longer_than_80_chars
import 'dart:ui' show Color;

import 'package:latlong2/latlong.dart';

import '../uf_config.dart';

/// Roraima (15 municípios, 2 mesorregiões).
const UFConfig ufRR = UFConfig(
  sigla: 'RR',
  nome: 'Roraima',
  totalMunicipios: 15,
  assetPath: 'assets/geo/rr-municipios.topo.json',
  center: LatLng(1.8, -61.9),
  zoom: 6.1,
  nomes: _nomesRR,
  cores: _coresRR,
  keyOf: _chaveRR,
  fallbackKey: '1402',
  codigos: _codigosRR,
);

String _chaveRR(String codigoIbge) =>
    _codigosRR[codigoIbge] ?? '1402';

const Map<String, String> _nomesRR = {
  '1401': 'Norte de Roraima',
  '1402': 'Sul de Roraima',
};

const Map<String, Color> _coresRR = {
  '1401': Color(0xFF00897B),
  '1402': Color(0xFF1976D2),
};

/// código IBGE (7 dígitos) -> chave da mesorregião
const Map<String, String> _codigosRR = {
  '1400027': '1401', '1400050': '1401', '1400100': '1401',
  '1400159': '1401', '1400175': '1401', '1400407': '1401',
  '1400456': '1401', '1400704': '1401', '1400209': '1402',
  '1400233': '1402', '1400282': '1402', '1400308': '1402',
  '1400472': '1402', '1400506': '1402', '1400605': '1402',
};
