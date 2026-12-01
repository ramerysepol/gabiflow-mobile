// GERADO por tool/gerar_ufs.py a partir de ~/.gabiflow-tse/mapas — não editar à mão.
// ignore_for_file: lines_longer_than_80_chars
import 'dart:ui' show Color;

import 'package:latlong2/latlong.dart';

import '../uf_config.dart';

/// Amazonas (62 municípios, 4 mesorregiões).
const UFConfig ufAM = UFConfig(
  sigla: 'AM',
  nome: 'Amazonas',
  totalMunicipios: 62,
  assetPath: 'assets/geo/am-municipios.topo.json',
  center: LatLng(-3.8, -64.9),
  zoom: 4.9,
  nomes: _nomesAM,
  cores: _coresAM,
  keyOf: _chaveAM,
  fallbackKey: '1304',
  codigos: _codigosAM,
);

String _chaveAM(String codigoIbge) =>
    _codigosAM[codigoIbge] ?? '1304';

const Map<String, String> _nomesAM = {
  '1301': 'Norte Amazonense',
  '1302': 'Sudoeste Amazonense',
  '1303': 'Centro Amazonense',
  '1304': 'Sul Amazonense',
};

const Map<String, Color> _coresAM = {
  '1301': Color(0xFF00897B),
  '1302': Color(0xFF1976D2),
  '1303': Color(0xFF7B1FA2),
  '1304': Color(0xFFEF6C00),
};

/// código IBGE (7 dígitos) -> chave da mesorregião
const Map<String, String> _codigosAM = {
  '1300409': '1301', '1302108': '1301', '1302801': '1301',
  '1303205': '1301', '1303601': '1301', '1303809': '1301',
  '1300060': '1302', '1300201': '1302', '1300607': '1302',
  '1301001': '1302', '1301407': '1302', '1301506': '1302',
  '1301605': '1302', '1301654': '1302', '1301803': '1302',
  '1301951': '1302', '1302207': '1302', '1302306': '1302',
  '1303700': '1302', '1303908': '1302', '1304062': '1302',
  '1304237': '1302', '1300029': '1303', '1300086': '1303',
  '1300102': '1303', '1300300': '1303', '1300508': '1303',
  '1300631': '1303', '1300680': '1303', '1300839': '1303',
  '1301100': '1303', '1301159': '1303', '1301209': '1303',
  '1301308': '1303', '1301852': '1303', '1301902': '1303',
  '1302009': '1303', '1302504': '1303', '1302553': '1303',
  '1302603': '1303', '1302900': '1303', '1303007': '1303',
  '1303106': '1303', '1303403': '1303', '1303536': '1303',
  '1303569': '1303', '1303957': '1303', '1304005': '1303',
  '1304203': '1303', '1304260': '1303', '1304302': '1303',
  '1304401': '1303', '1300144': '1304', '1300706': '1304',
  '1300805': '1304', '1300904': '1304', '1301704': '1304',
  '1302405': '1304', '1302702': '1304', '1303304': '1304',
  '1303502': '1304', '1304104': '1304',
};
