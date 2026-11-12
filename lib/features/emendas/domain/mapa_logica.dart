// Lógica pura do mapa de emendas por município (espelha MapaEmendas.tsx da
// web): UF do mapa, escala de cor por valor, legenda, acerto do toque e link
// da Mesa filtrada.

import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

import '../data/models/painel_modelos.dart';

/// UF com maior valor destinado; sem UF nos dados usa [padrao] (e BA no fim).
String ufDominante(List<MunicipioMapa> municipios, {String? padrao}) {
  final soma = <String, double>{};
  for (final m in municipios) {
    final uf = m.uf;
    if (uf != null && uf.isNotEmpty) {
      soma[uf.toUpperCase()] = (soma[uf.toUpperCase()] ?? 0) + m.valor;
    }
  }
  if (soma.isEmpty) return (padrao ?? 'BA').toUpperCase();
  final ordenado = soma.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  return ordenado.first.key;
}

/// Municípios da [uf]; os sem UF informada entram (a web faz `m.uf ?? uf`).
List<MunicipioMapa> municipiosDaUf(List<MunicipioMapa> todos, String uf) => [
  for (final m in todos)
    if ((m.uf ?? uf).toUpperCase() == uf.toUpperCase()) m,
];

/// Opacidade 0,2–1,0 em escala logarítmica do [valor] sobre o [maximo].
double opacidadeValor(double valor, double maximo) {
  if (maximo <= 0 || valor <= 0) return 0.15;
  final r = (math.log(valor + 1) / math.log(maximo + 1)).clamp(0.0, 1.0);
  return 0.2 + r * 0.8;
}

class FaixaLegenda {
  /// Valor máximo da faixa (inclusive).
  final double ate;
  final double opacidade;
  const FaixaLegenda(this.ate, this.opacidade);
}

/// [n] faixas crescentes da legenda, coerentes com [opacidadeValor].
List<FaixaLegenda> faixasLegenda(double maximo, {int n = 4}) {
  if (maximo <= 0) return const [];
  return [
    for (var i = 1; i <= n; i++)
      FaixaLegenda(
        i == n ? maximo : math.exp(i / n * math.log(maximo + 1)) - 1,
        opacidadeValor(
          i == n ? maximo : math.exp(i / n * math.log(maximo + 1)) - 1,
          maximo,
        ),
      ),
  ];
}

/// Ray casting: o [ponto] está dentro do [anel]?
bool pontoNoPoligono(LatLng ponto, List<LatLng> anel) {
  var dentro = false;
  for (var i = 0, j = anel.length - 1; i < anel.length; j = i++) {
    final a = anel[i];
    final b = anel[j];
    final cruza =
        (a.latitude > ponto.latitude) != (b.latitude > ponto.latitude) &&
        ponto.longitude <
            (b.longitude - a.longitude) *
                    (ponto.latitude - a.latitude) /
                    (b.latitude - a.latitude) +
                a.longitude;
    if (cruza) dentro = !dentro;
  }
  return dentro;
}

/// Rota da Mesa de destinações com [filtros] (ano e esfera do painel primeiro).
String linkMesa(Map<String, String> filtros, {int? ano, String? esfera}) {
  final q = <String, String>{
    if (ano != null) 'ano': '$ano',
    if (esfera != null) 'esfera': esfera,
    ...filtros,
  };
  return Uri(path: '/home/emendas/destinacoes', queryParameters: q).toString();
}

/// Atalho: Mesa filtrada pelo município (código IBGE).
String linkMesaMunicipio(String ibge, {int? ano, String? esfera}) =>
    linkMesa({'municipioIbge': ibge}, ano: ano, esfera: esfera);
