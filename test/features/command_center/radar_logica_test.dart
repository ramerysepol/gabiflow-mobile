import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/command_center/data/models/ia_models.dart';
import 'package:gabiflow_mobile/features/command_center/domain/radar_logica.dart';

IaRadarMunicipio m(String n, int v, String c, double s) => IaRadarMunicipio(
  nomeMunicipio: n,
  votos: v,
  constituintes: 0,
  demandas: 0,
  score: s,
  classificacao: c,
);

IaAlertaModel a(String t) =>
    IaAlertaModel(tipo: t, titulo: t, descricao: '', icone: '');

void main() {
  test('alertas sem presença filtram e limitam', () {
    final l = [
      for (var i = 0; i < 8; i++) m('A$i', 100, 'apenas_votos', 1),
      m('F', 1, 'forte', 9),
    ];
    expect(radarAlertasSemPresenca(l).length, 6);
  });

  test('ordenar radar', () {
    final l = [m('B', 10, 'forte', 1), m('A', 50, 'forte', 2)];
    expect(ordenarRadar(l, OrdemRadar.votos).first.nomeMunicipio, 'A');
    expect(ordenarRadar(l, OrdemRadar.nome).first.nomeMunicipio, 'A');
    expect(ordenarRadar(l, OrdemRadar.score).first.nomeMunicipio, 'A');
  });

  test('agrupar alertas na ordem da web', () {
    final g = agruparAlertas([a('info'), a('urgente'), a('xyz'), a('risco')]);
    expect(g.keys.toList(), ['urgente', 'risco', 'info']);
    expect(g['info']!.length, 2);
  });
}
