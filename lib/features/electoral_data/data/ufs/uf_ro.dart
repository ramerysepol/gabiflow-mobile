// GERADO por tool/gerar_ufs.py a partir de ~/.gabiflow-tse/mapas — não editar à mão.
// ignore_for_file: lines_longer_than_80_chars
import 'dart:ui' show Color;

import 'package:latlong2/latlong.dart';

import '../uf_config.dart';

/// Rondônia (52 municípios, 2 mesorregiões).
const UFConfig ufRO = UFConfig(
  sigla: 'RO',
  nome: 'Rondônia',
  totalMunicipios: 52,
  assetPath: 'assets/geo/ro-municipios.topo.json',
  center: LatLng(-10.8, -63.3),
  zoom: 6.2,
  nomes: _nomesRO,
  cores: _coresRO,
  keyOf: _chaveRO,
  fallbackKey: '1102',
  codigos: _codigosRO,
);

String _chaveRO(String codigoIbge) =>
    _codigosRO[codigoIbge] ?? '1102';

const Map<String, String> _nomesRO = {
  '1101': 'Madeira-Guaporé',
  '1102': 'Leste Rondoniense',
};

const Map<String, Color> _coresRO = {
  '1101': Color(0xFF00897B),
  '1102': Color(0xFF1976D2),
};

/// código IBGE (7 dígitos) -> chave da mesorregião
const Map<String, String> _codigosRO = {
  '1100080': '1101', '1100106': '1101', '1100205': '1101',
  '1100338': '1101', '1100452': '1101', '1100700': '1101',
  '1100809': '1101', '1100940': '1101', '1101104': '1101',
  '1101492': '1101', '1100015': '1102', '1100023': '1102',
  '1100031': '1102', '1100049': '1102', '1100056': '1102',
  '1100064': '1102', '1100072': '1102', '1100098': '1102',
  '1100114': '1102', '1100122': '1102', '1100130': '1102',
  '1100148': '1102', '1100155': '1102', '1100189': '1102',
  '1100254': '1102', '1100262': '1102', '1100288': '1102',
  '1100296': '1102', '1100304': '1102', '1100320': '1102',
  '1100346': '1102', '1100379': '1102', '1100403': '1102',
  '1100502': '1102', '1100601': '1102', '1100908': '1102',
  '1100924': '1102', '1101005': '1102', '1101203': '1102',
  '1101302': '1102', '1101401': '1102', '1101435': '1102',
  '1101450': '1102', '1101468': '1102', '1101476': '1102',
  '1101484': '1102', '1101500': '1102', '1101559': '1102',
  '1101609': '1102', '1101708': '1102', '1101757': '1102',
  '1101807': '1102',
};
