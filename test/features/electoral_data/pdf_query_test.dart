import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/electoral_data/domain/pdf_query.dart';

void main() {
  test('comparativo municipios nao envia municipio', () {
    final q = queryPdfComparativo(
      tipo: 'municipios',
      ano: 2026,
      estado: 'BA',
      sequenciais: ['1', '2'],
      municipio: '2927408',
    );
    expect(q, {
      'tipo': 'municipios',
      'ano': '2026',
      'estado': 'BA',
      'sequenciais': '1,2',
    });
  });

  test('comparativo secoes exige 2 candidatos e envia bairro/zona', () {
    expect(
      () => queryPdfComparativo(
        tipo: 'secoes',
        ano: 2024,
        estado: 'BA',
        sequenciais: ['1', '2', '3'],
      ),
      throwsArgumentError,
    );
    final q = queryPdfComparativo(
      tipo: 'secoes',
      ano: 2024,
      estado: 'BA',
      sequenciais: ['1', '2'],
      municipio: '2927408',
      bairro: 'Centro',
      zona: '',
    );
    expect(q['bairro'], 'Centro');
    expect(q.containsKey('zona'), false);
  });

  test('comparativo exige ao menos 2', () {
    expect(
      () => queryPdfComparativo(
        tipo: 'bairros',
        ano: 2024,
        estado: 'BA',
        sequenciais: ['1'],
      ),
      throwsArgumentError,
    );
  });

  test('hierarquia omite filtros vazios e min_votos zero', () {
    final q = queryPdfHierarquia(
      sequencial: '9',
      ano: 2024,
      estado: 'BA',
      municipio: '1',
      minVotos: 0,
    );
    expect(q, {
      'sequencial': '9',
      'ano': '2024',
      'estado': 'BA',
      'municipio': '1',
      'modo': 'geral',
    });
    final q2 = queryPdfHierarquia(
      sequencial: '9',
      ano: 2024,
      estado: 'BA',
      municipio: '1',
      modo: 'zona',
      zona: '12',
      minVotos: 5,
    );
    expect(q2['zona'], '12');
    expect(q2['min_votos'], '5');
  });

  test('relatorio comparativo so envia municipio no escopo municipio', () {
    final g = queryPdfRelatorioComparativo(
      sequencial: '1',
      ano: 2026,
      estado: 'BA',
      municipio: 'X',
      anoAnterior: 2022,
    );
    expect(g.containsKey('municipio'), false);
    expect(g['ano_anterior'], '2022');
    final m = queryPdfRelatorioComparativo(
      sequencial: '1',
      ano: 2026,
      estado: 'BA',
      escopo: 'municipio',
      municipio: '2927408',
    );
    expect(m['municipio'], '2927408');
  });

  test('relatorio candidato e candidaturas', () {
    expect(
      queryPdfRelatorioCandidato(sequencial: '1', ano: 2026, estado: 'BA'),
      {'sequencial': '1', 'ano': '2026', 'estado': 'BA'},
    );
    expect(queryCandidaturas(sequencial: '1', ano: 2026), {
      'sequencial': '1',
      'ano': '2026',
    });
  });
}
