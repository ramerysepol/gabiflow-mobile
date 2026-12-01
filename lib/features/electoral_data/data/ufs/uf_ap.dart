// GERADO por tool/gerar_ufs.py a partir de ~/.gabiflow-tse/mapas — não editar à mão.
// ignore_for_file: lines_longer_than_80_chars
import 'dart:ui' show Color;

import 'package:latlong2/latlong.dart';

import '../uf_config.dart';

/// Amapá (16 municípios, 2 mesorregiões).
const UFConfig ufAP = UFConfig(
  sigla: 'AP',
  nome: 'Amapá',
  totalMunicipios: 16,
  assetPath: 'assets/geo/ap-municipios.topo.json',
  center: LatLng(1.6, -52.4),
  zoom: 6.3,
  nomes: _nomesAP,
  cores: _coresAP,
  keyOf: _chaveAP,
  fallbackKey: '1602',
  codigos: _codigosAP,
);

String _chaveAP(String codigoIbge) =>
    _codigosAP[codigoIbge] ?? '1602';

const Map<String, String> _nomesAP = {
  '1601': 'Norte do Amapá',
  '1602': 'Sul do Amapá',
};

const Map<String, Color> _coresAP = {
  '1601': Color(0xFF00897B),
  '1602': Color(0xFF1976D2),
};

/// código IBGE (7 dígitos) -> chave da mesorregião
const Map<String, String> _codigosAP = {
  '1600105': '1601', '1600204': '1601', '1600501': '1601',
  '1600550': '1601', '1600709': '1601', '1600055': '1602',
  '1600154': '1602', '1600212': '1602', '1600238': '1602',
  '1600253': '1602', '1600279': '1602', '1600303': '1602',
  '1600402': '1602', '1600535': '1602', '1600600': '1602',
  '1600808': '1602',
};
