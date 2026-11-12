import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/electoral_data/data/models/estatisticas_model.dart';
import 'package:gabiflow_mobile/features/electoral_data/domain/partidos_logica.dart';

PartidoRankingItem p(String s, int c, int e, int v) => PartidoRankingItem(
  sigla: s,
  candidatos: c,
  eleitos: e,
  suplentes: 0,
  votos: v,
);

void main() {
  final lista = [
    p('PT', 10, 5, 900),
    p('UNIÃO', 20, 2, 500),
    p('MDB', 0, 0, 0),
  ];

  test('taxa e desempenho', () {
    expect(taxaEleicaoPartido(lista[0]), 50);
    expect(taxaEleicaoPartido(lista[2]), 0);
    expect(desempenhoPartido(50), 'Excelente');
    expect(desempenhoPartido(30), 'Bom');
    expect(desempenhoPartido(29), 'Regular');
  });

  test('busca sem acento e ordenação', () {
    expect(filtrarOrdenarPartidos(lista, busca: 'uniao').single.sigla, 'UNIÃO');
    expect(filtrarOrdenarPartidos(lista).first.sigla, 'PT');
    expect(
      filtrarOrdenarPartidos(lista, ordem: OrdemPartido.candidatos).first.sigla,
      'UNIÃO',
    );
    expect(
      filtrarOrdenarPartidos(lista, ordem: OrdemPartido.sigla).first.sigla,
      'MDB',
    );
  });

  test('modelo tolera ausência de total_geral e municipios', () {
    final m = EstatisticasModel.fromJson({
      'partidos': {'total': 5, 'ranking': <dynamic>[]},
    });
    expect(m.totalGeralPartidos, 5);
    expect(m.municipios, isNull);
    final n = EstatisticasModel.fromJson({
      'partidos': {'total': 5, 'total_geral': 9, 'ranking': <dynamic>[]},
      'municipios': {'total': 100, 'percentual': 50, 'descricao': 'de 200'},
    });
    expect(n.totalGeralPartidos, 9);
    expect(n.municipios!.total, 100);
  });
}
