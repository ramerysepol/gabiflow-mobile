import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/command_center/data/models/transferencia_models.dart';
import 'package:gabiflow_mobile/features/command_center/data/services/transferencia_xlsx_abas.dart';

ApoiadorModel _ap(String n, int v, {String res = ''}) => ApoiadorModel(
  sequencial: n,
  ano: 2024,
  nomeUrna: n,
  cargo: 'Vereador',
  numero: '12345',
  partido: 'ABC',
  votosTotal: v,
  resultado: res,
);

List<AbaXlsx> _montar(List<SugestaoApoiadorModel>? sug, {String mun = ''}) =>
    montarAbasTransferencia(
      nomeCandidato: 'João',
      cargo: 'Deputado Federal',
      ano: 2026,
      anoApoio: 2024,
      uf: 'BA',
      municipio: mun,
      selecionados: [
        _ap('A', 100, res: 'Eleito'),
        _ap('B', 50),
      ],
      sugestoes: sug,
    );

void main() {
  test('sem sugestões: abas Resumo e Apoiadores, totais corretos', () {
    final abas = _montar(null);
    expect(abas.map((a) => a.nome), ['Resumo', 'Apoiadores']);
    expect(abas[0].linhas[5], ['Município', 'O da candidatura']);
    expect(abas[0].linhas.last, ['Sugestões da IA geradas', 'Não geradas']);
    expect(abas[0].linhas[7], ['Total de votos dos apoiadores', 150]);
    expect(abas[1].linhaTotais, ['Total', '', '', '', 150, '']);
    expect(abas[1].colunas[4].titulo, 'Votos em 2024');
    expect(abas[1].linhas[1].last, isNull);
  });

  test('com sugestões: aba Sugestões com rótulo de afinidade e score', () {
    final abas = _montar([
      SugestaoApoiadorModel(
        apoiador: _ap('C', 10),
        score: 0.5,
        afinidade: 'media',
      ),
    ], mun: ' Salvador ');
    expect(abas.map((a) => a.nome), ['Resumo', 'Apoiadores', 'Sugestões']);
    expect(abas[0].linhas[5], ['Município', 'Salvador']);
    expect(abas[2].linhas.first.take(3), ['Média', 0.5, 'C']);
  });

  test('nome do arquivo', () {
    expect(
      nomeArquivoTransferencia('João da Silva', 2024, 2026),
      'transferencia-votos-joao-da-silva-2024-2026.xlsx',
    );
  });
}
