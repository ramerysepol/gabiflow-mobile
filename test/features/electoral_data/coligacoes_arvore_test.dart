import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/electoral_data/data/models/coligacoes_hierarquia_model.dart';
import 'package:gabiflow_mobile/features/electoral_data/domain/busca_lista_logica.dart';
import 'package:gabiflow_mobile/features/electoral_data/domain/coligacoes_arvore_logica.dart';

CandidatoColigacao cand(
  String nome,
  int votos, {
  String resultado = 'Não eleito',
  bool eleito = false,
  bool suplente = false,
}) => CandidatoColigacao(
  sequencial: nome,
  numero: '1',
  nomeUrna: nome,
  nome: nome,
  siglaPartido: 'X',
  votos: votos,
  resultado: resultado,
  foiEleito: eleito,
  ehSuplente: suplente,
);

ColigacaoMajoritariaModel colig(String seq) => ColigacaoMajoritariaModel(
  sequencial: seq,
  nome: seq,
  subcoligacoes: const [],
  candidatos: 0,
  eleitos: 0,
  votos: 0,
);

void main() {
  group('rotuloStatusCandidato', () {
    test('eleito, suplente e não eleito', () {
      expect(rotuloStatusCandidato(cand('a', 1, eleito: true)), 'ELEITO');
      expect(
        rotuloStatusCandidato(cand('a', 1, resultado: 'Eleito por QP')),
        'ELEITO',
      );
      expect(rotuloStatusCandidato(cand('a', 1, suplente: true)), 'SUPLENTE');
      expect(
        rotuloStatusCandidato(cand('a', 1, resultado: 'Suplente')),
        'SUPLENTE',
      );
      expect(
        rotuloStatusCandidato(cand('a', 1, resultado: 'Não eleito')),
        'NÃO ELEITO',
      );
      expect(
        rotuloStatusCandidato(cand('a', 1, resultado: 'Nao eleito')),
        'NÃO ELEITO',
      );
    });
  });

  test('ordenarCandidatos: eleitos, suplentes, demais; votos desc', () {
    final r = ordenarCandidatos([
      cand('naoA', 900),
      cand('supl', 500, suplente: true),
      cand('eleB', 100, eleito: true),
      cand('eleA', 300, eleito: true),
    ]);
    expect(r.map((c) => c.nome), ['eleA', 'eleB', 'supl', 'naoA']);
  });

  test('ordenarColigacoes manda OUTROS para o fim sem reordenar o resto', () {
    final r = ordenarColigacoes([colig('OUTROS'), colig('2'), colig('1')]);
    expect(r.map((c) => c.sequencial), ['2', '1', 'OUTROS']);
  });

  group('cargos', () {
    test('anoMunicipal', () {
      expect(anoMunicipal(2024), isTrue);
      expect(anoMunicipal(2022), isFalse);
    });

    test('cargosParaArvore filtra por tipo de eleição', () {
      const todos = [
        'governador',
        'prefeito',
        'vereador',
        'deputado_federal',
        'deputado_estadual',
        'senador',
      ];
      expect(cargosParaArvore(todos, 2024), ['prefeito', 'vereador']);
      expect(cargosParaArvore(todos, 2022), [
        'deputado_federal',
        'deputado_estadual',
      ]);
      expect(cargosParaArvore(const [], 2024), ['prefeito', 'vereador']);
    });

    test('cargoInicialArvore respeita o selecionado, senão o proporcional', () {
      const m = ['prefeito', 'vereador'];
      expect(cargoInicialArvore('prefeito', m), 'prefeito');
      expect(cargoInicialArvore('', m), 'vereador');
      expect(
        cargoInicialArvore('senador', [
          'deputado_federal',
          'deputado_estadual',
        ]),
        'deputado_federal',
      );
    });
  });

  test('filtrarPorNome ignora acento e caixa; rotuloContagem', () {
    final itens = ['São Paulo', 'Salvador', 'Lauro de Freitas'];
    expect(filtrarPorNome(itens, 'sao', (s) => [s]), ['São Paulo']);
    expect(filtrarPorNome(itens, '  ', (s) => [s]), itens);
    expect(rotuloContagem(3, 500), '3 de 500');
    expect(rotuloContagem(10, 4), '10 de 10');
  });

  test('HierarquiaColigacoesModel.fromJson', () {
    final h = HierarquiaColigacoesModel.fromJson({
      'filtros': {'nome_municipio': 'Salvador'},
      'hierarquia': [
        {
          'coligacao_majoritaria': {'sequencial': 'OUTROS', 'nome': 'Outros'},
          'subcoligacoes': [
            {
              'sequencial': '9',
              'nome': 'Fed X',
              'eh_federacao': true,
              'metricas': {'total_candidatos': '3', 'taxa_eleicao': 33.3},
              'candidatos': [
                {'sequencial': 1, 'votos_nominais': '10', 'foi_eleito': true},
              ],
              'votos_legenda': [
                {'sigla': 'PT', 'votos_legenda': 5},
              ],
            },
          ],
          'metricas_consolidadas': {'total_votos_proporcionais': 15},
        },
      ],
      'resumo': {'total_federacoes': 2, 'total_votos': '99'},
    });
    expect(h.nomeMunicipio, 'Salvador');
    expect(h.coligacoes.single.ehOutros, isTrue);
    expect(h.coligacoes.single.votos, 15);
    final s = h.coligacoes.single.subcoligacoes.single;
    expect(s.ehFederacao, isTrue);
    expect(s.metricas.candidatos, 3);
    expect(s.candidatos.single.votos, 10);
    expect(s.votosLegenda.single.votos, 5);
    expect(h.resumo.federacoes, 2);
    expect(h.resumo.votos, 99);
  });
}
