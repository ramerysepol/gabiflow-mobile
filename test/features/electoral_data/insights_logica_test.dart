import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/electoral_data/data/models/municipio_voto_model.dart';
import 'package:gabiflow_mobile/features/electoral_data/domain/insights_logica.dart';

MunicipioVotoModel _m(String n, int votos, double pct) => MunicipioVotoModel(
  idMunicipio: n,
  nomeMunicipio: n,
  votosMunicipio: votos,
  percentualMunicipio: pct,
);

void main() {
  test('redutos: menos de 5 municípios é insuficiente', () {
    final r = calcularRedutos([_m('a', 1, 1), _m('b', 1, 1)], 10);
    expect(r.suficiente, isFalse);
  });

  test('redutos: classifica fortes e moderados por desvio-padrão', () {
    // pcts: 1,1,1,1,1,1,1,1,1,10 -> média 1.9, desvio 2.7
    // 10 > 1.9+1.5*2.7=5.95 (forte); 1 < 1.9+0.5*2.7=3.25 (nenhum)
    final base = [for (var i = 0; i < 9; i++) _m('m$i', 10, 1)];
    final r = calcularRedutos([...base, _m('forte', 100, 10)], 200);
    expect(r.suficiente, isTrue);
    expect(r.fortes.map((x) => x.municipio.nomeMunicipio), ['forte']);
    expect(r.moderados, isEmpty);
    expect(r.pctVotosRedutos, 50);
    expect(r.fortes.first.sigma, closeTo(3.0, 0.01));
  });

  test('redutos: moderado entre 0,5σ e 1,5σ', () {
    // média 4, desvio ~2.449 (valores 1,1,1,1,10... ajustado)
    final ms = [
      _m('a', 1, 2),
      _m('b', 1, 2),
      _m('c', 1, 2),
      _m('d', 1, 2),
      _m('e', 1, 2),
      _m('f', 1, 2),
      _m('g', 5, 5),
    ];
    final r = calcularRedutos(ms, 100);
    // média 2.428, desvio 1.0; g: 5 > média+1.5σ -> forte
    expect(r.fortes.length, 1);
    final r2 = calcularRedutos([
      _m('a', 1, 0),
      _m('b', 1, 0),
      _m('c', 1, 0),
      _m('d', 1, 0),
      _m('e', 1, 4),
      _m('f', 1, 4),
      _m('g', 1, 4),
      _m('h', 1, 4),
    ], 8);
    // média 2, desvio 2: 4 > 3 (0.5σ) e 4 <= 5 (1.5σ) -> moderado
    expect(r2.moderados.length, 4);
    expect(r2.fortes, isEmpty);
    expect(r2.pctVotosRedutos, 50);
  });

  test('redutos: desvio zero não gera redutos nem divisão por zero', () {
    final r = calcularRedutos([for (var i = 0; i < 6; i++) _m('$i', 1, 2)], 6);
    expect(r.totalRedutos, 0);
  });

  test('concentração: top5/10/20 e alertas', () {
    final ms = [for (var i = 0; i < 25; i++) _m('$i', i == 0 ? 80 : 1, 1)];
    final r = calcularConcentracao(ms, 104);
    expect(r.suficiente, isTrue);
    expect(r.top5, closeTo(84 / 104 * 100, 0.001));
    expect(r.top10, closeTo(89 / 104 * 100, 0.001));
    expect(r.concentrada, isTrue);
    expect(r.distribuida, isFalse);
    expect(
      r.segTop5 + r.segTop6a10 + r.segTop11a20 + r.segDemais,
      closeTo(100, 0.001),
    );
  });

  test('concentração: distribuída e dados insuficientes', () {
    final ms = [for (var i = 0; i < 100; i++) _m('$i', 1, 1)];
    expect(calcularConcentracao(ms, 100).distribuida, isTrue);
    expect(calcularConcentracao([], 10).suficiente, isFalse);
    expect(calcularConcentracao(ms, 0).suficiente, isFalse);
  });

  test('cobertura', () {
    final c = calcularCobertura(100, 400);
    expect(c.semVotos, 300);
    expect(c.pct, 25);
    expect(calcularCobertura(0, 400).pct, 0);
  });
}
