import 'dart:math' as math;

import '../data/models/municipio_voto_model.dart';

/// Lógica pura dos insights do candidato — porte de InsightRedutos.tsx e
/// InsightConcentracao.tsx / insights/page.tsx da web.

/// Mínimo de municípios para a análise de redutos.
const minMunicipiosRedutos = 5;

class MunicipioReduto {
  const MunicipioReduto(this.municipio, this.sigma);
  final MunicipioVotoModel municipio;

  /// Desvios-padrão acima da média do percentual (badge "+1.8σ").
  final double sigma;
}

class RedutosResultado {
  const RedutosResultado({
    required this.suficiente,
    this.fortes = const [],
    this.moderados = const [],
    this.pctVotosRedutos = 0,
  });

  /// false quando há menos de [minMunicipiosRedutos] municípios.
  final bool suficiente;
  final List<MunicipioReduto> fortes;
  final List<MunicipioReduto> moderados;

  /// % dos votos totais concentrados nos redutos (fortes + moderados).
  final double pctVotosRedutos;

  int get totalRedutos => fortes.length + moderados.length;
}

class ConcentracaoResultado {
  const ConcentracaoResultado({
    required this.suficiente,
    this.top5 = 0,
    this.top10 = 0,
    this.top20 = 0,
  });

  final bool suficiente;

  /// Percentuais acumulados do total de votos.
  final double top5;
  final double top10;
  final double top20;

  double get segTop5 => top5;
  double get segTop6a10 => top10 - top5;
  double get segTop11a20 => top20 - top10;
  double get segDemais => math.max(100 - top20, 0);

  /// Mais de 80% dos votos nos 10 maiores municípios.
  bool get concentrada => top10 > 80;

  /// Menos de 50% dos votos nos 20 maiores municípios.
  bool get distribuida => top20 < 50;
}

class CoberturaResultado {
  const CoberturaResultado(this.comVotos, this.semVotos, this.pct);
  final int comVotos;
  final int semVotos;
  final double pct;
}

({double media, double desvio}) _estatisticas(List<double> v) {
  if (v.isEmpty) return (media: 0, desvio: 0);
  final media = v.reduce((a, b) => a + b) / v.length;
  final variancia =
      v.fold<double>(0, (acc, x) => acc + math.pow(x - media, 2)) / v.length;
  return (media: media, desvio: math.sqrt(variancia));
}

/// Fortes: pct > média + 1,5σ. Moderados: média + 0,5σ < pct <= média + 1,5σ.
RedutosResultado calcularRedutos(
  List<MunicipioVotoModel> municipios,
  int totalVotos,
) {
  if (municipios.length < minMunicipiosRedutos) {
    return const RedutosResultado(suficiente: false);
  }
  final e = _estatisticas(
    municipios.map((m) => m.percentualMunicipio).toList(),
  );
  MunicipioReduto mk(MunicipioVotoModel m) => MunicipioReduto(
    m,
    e.desvio > 0 ? (m.percentualMunicipio - e.media) / e.desvio : 0,
  );

  final fortes = municipios
      .where((m) => m.percentualMunicipio > e.media + 1.5 * e.desvio)
      .map(mk)
      .toList();
  final moderados = municipios
      .where(
        (m) =>
            m.percentualMunicipio > e.media + 0.5 * e.desvio &&
            m.percentualMunicipio <= e.media + 1.5 * e.desvio,
      )
      .map(mk)
      .toList();

  final votos = [
    ...fortes,
    ...moderados,
  ].fold<int>(0, (s, r) => s + r.municipio.votosMunicipio);
  return RedutosResultado(
    suficiente: true,
    fortes: fortes,
    moderados: moderados,
    pctVotosRedutos: totalVotos > 0 ? votos / totalVotos * 100 : 0,
  );
}

double _pctDoTotal(List<MunicipioVotoModel> fatia, int total) {
  if (total == 0) return 0;
  return fatia.fold<int>(0, (s, m) => s + m.votosMunicipio) / total * 100;
}

ConcentracaoResultado calcularConcentracao(
  List<MunicipioVotoModel> municipios,
  int totalVotos,
) {
  if (municipios.isEmpty || totalVotos == 0) {
    return const ConcentracaoResultado(suficiente: false);
  }
  final ord = [...municipios]
    ..sort((a, b) => b.votosMunicipio.compareTo(a.votosMunicipio));
  return ConcentracaoResultado(
    suficiente: true,
    top5: _pctDoTotal(ord.take(5).toList(), totalVotos),
    top10: _pctDoTotal(ord.take(10).toList(), totalVotos),
    top20: _pctDoTotal(ord.take(20).toList(), totalVotos),
  );
}

/// Cobertura geográfica: municípios com/sem votos e % sobre o total da UF.
CoberturaResultado calcularCobertura(int comVotos, int totalMunicipiosUf) {
  final sem = totalMunicipiosUf - comVotos;
  final pct = comVotos > 0 && totalMunicipiosUf > 0
      ? comVotos / totalMunicipiosUf * 100
      : 0.0;
  return CoberturaResultado(comVotos, sem, pct);
}
