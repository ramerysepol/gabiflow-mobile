/// Cálculos do mapa de munícipes: bbox, parâmetros, cores e agrupamento.
/// Lógica pura (sem Flutter), coberta por teste.
library;

import 'dart:math' as math;

import '../data/models/constituent_filters.dart';
import 'filtros_query.dart';
import 'nivel_apoio.dart';

class PontoMapa {
  const PontoMapa({
    required this.id,
    required this.nome,
    required this.latitude,
    required this.longitude,
    this.nivelApoio,
    this.bairro,
    this.cidade,
  });

  final String id;
  final String nome;
  final double latitude;
  final double longitude;
  final String? nivelApoio;
  final String? bairro;
  final String? cidade;

  /// Descarta pontos sem coordenada válida (nunca desenha em 0,0).
  static PontoMapa? deJson(Map<String, dynamic> j) {
    final lat = _numero(j['latitude']);
    final lng = _numero(j['longitude']);
    if (lat == null || lng == null) return null;
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return null;
    return PontoMapa(
      id: j['id']?.toString() ?? '',
      nome: j['nome']?.toString() ?? '',
      latitude: lat,
      longitude: lng,
      nivelApoio: j['nivel_apoio']?.toString(),
      bairro: j['bairro']?.toString(),
      cidade: j['cidade']?.toString(),
    );
  }
}

double? _numero(Object? v) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v.replaceAll(',', '.'));
  return null;
}

class RespostaMapa {
  const RespostaMapa({
    required this.pontos,
    required this.total,
    required this.totalFiltrado,
    required this.truncado,
  });

  final List<PontoMapa> pontos;
  final int total;
  final int totalFiltrado;
  final bool truncado;

  factory RespostaMapa.fromJson(Map<String, dynamic> j) => RespostaMapa(
    pontos: (j['pontos'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(PontoMapa.deJson)
        .whereType<PontoMapa>()
        .toList(),
    total: (_numero(j['total']) ?? 0).toInt(),
    totalFiltrado: (_numero(j['total_filtrado']) ?? 0).toInt(),
    truncado: j['truncado'] == true,
  );
}

/// `minLat,minLng,maxLat,maxLng` com a margem [folga] (fração do tamanho)
/// para não recarregar a cada pequeno arraste.
String formatarBbox(
  double minLat,
  double minLng,
  double maxLat,
  double maxLng, {
  double folga = 0.1,
}) {
  final dLat = (maxLat - minLat) * folga;
  final dLng = (maxLng - minLng) * folga;
  double c(double v, double lim) => v.clamp(-lim, lim).toDouble();
  String f(double v) => v.toStringAsFixed(6);
  return [
    f(c(minLat - dLat, 90)),
    f(c(minLng - dLng, 180)),
    f(c(maxLat + dLat, 90)),
    f(c(maxLng + dLng, 180)),
  ].join(',');
}

const limiteMapaPadrao = 1000;

/// Mesmos filtros da lista, sem paginação/ordenação/sorteio, mais bbox/limit.
Map<String, dynamic> parametrosDoMapa({
  required ConstituentFilters filtros,
  String? busca,
  String? bbox,
  int limit = limiteMapaPadrao,
}) {
  final p = parametrosDaLista(
    filtros: filtros.copyWith(
      ordenarPor: null,
      ordemDescendente: false,
      linhaSorteio: null,
    ),
    busca: busca,
  );
  p
    ..remove('page')
    ..remove('sortBy')
    ..remove('sortOrder')
    ..remove('lotteryLine');
  p['limit'] = limit.clamp(1, 5000);
  if (bbox != null && bbox.isNotEmpty) p['bbox'] = bbox;
  return p;
}

/// Cores da web (map.tsx): alto verde, médio azul, baixo amarelo,
/// contrário vermelho, demais cinza. Valor ARGB.
int corArgbDoNivel(String? nivel) => switch (tomDoNivelApoio(nivel)) {
  TomApoio.alto => 0xFF4CAF50,
  TomApoio.medio => 0xFF2196F3,
  TomApoio.baixo => 0xFFFFC107,
  TomApoio.oposicao => 0xFFF44336,
  TomApoio.neutro => 0xFF9E9E9E,
};

/// Grupo de pontos próximos (ou um ponto isolado).
class GrupoMapa {
  const GrupoMapa({
    required this.latitude,
    required this.longitude,
    required this.pontos,
  });

  final double latitude;
  final double longitude;
  final List<PontoMapa> pontos;

  bool get unico => pontos.length == 1;
}

/// Agrupa por grade: quando há mais pontos que [limiteSemAgrupar], divide o
/// mapa em células de ~[celulaPx] pixels no [zoom] dado. Abaixo do limite
/// devolve um grupo por ponto.
List<GrupoMapa> agruparPontos(
  List<PontoMapa> pontos, {
  required double zoom,
  int limiteSemAgrupar = 150,
  double celulaPx = 56,
}) {
  if (pontos.length <= limiteSemAgrupar) {
    return [
      for (final p in pontos)
        GrupoMapa(latitude: p.latitude, longitude: p.longitude, pontos: [p]),
    ];
  }
  // Graus por pixel no zoom dado (tile de 256px cobre 360 graus de longitude).
  final grausPorPx = 360 / (256 * math.pow(2, zoom));
  final celula = grausPorPx * celulaPx;
  final celulas = <String, List<PontoMapa>>{};
  for (final p in pontos) {
    final chave =
        '${(p.latitude / celula).floor()}:${(p.longitude / celula).floor()}';
    (celulas[chave] ??= []).add(p);
  }
  return [
    for (final lista in celulas.values)
      GrupoMapa(
        latitude:
            lista.fold<double>(0, (a, p) => a + p.latitude) / lista.length,
        longitude:
            lista.fold<double>(0, (a, p) => a + p.longitude) / lista.length,
        pontos: lista,
      ),
  ];
}
