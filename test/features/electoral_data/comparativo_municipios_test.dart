import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/electoral_data/data/models/comparacao_model.dart';
import 'package:gabiflow_mobile/features/electoral_data/domain/comparativo_municipios_logica.dart';

Map<String, dynamic> _cand(String s) => {'sequencial': s, 'nome': 'N$s'};

void main() {
  group('montarMunicipio / resumirMunicipios', () {
    final ms = [
      montarMunicipio(id: '1', nome: 'Alfa', votos: [10, 5, 5]),
      montarMunicipio(id: '2', nome: 'Beta', votos: [1, 8, 8]),
      montarMunicipio(id: '3', nome: 'Gama', votos: [0, 0, 9]),
    ];

    test('rótulos e diferença do líder', () {
      expect(ms[0].rotuloVencedor, 'A');
      expect(ms[0].diferencaLider, 5);
      expect(ms[1].rotuloVencedor, 'Empate B/C');
      expect(ms[1].empate, isTrue);
      expect(ms[2].vencedorIdx, 2);
    });

    test('placar, totais e empates', () {
      final r = resumirMunicipios(ms, 3);
      expect(r.totais, [11, 13, 22]);
      expect(r.placar, [1, 0, 1]);
      expect(r.empates, 1);
    });

    test('chave de ordenação', () {
      expect(chaveMunicipioComparado(ms[0], 0, 3), 'alfa');
      expect(chaveMunicipioComparado(ms[0], 2, 3), 5);
      expect(chaveMunicipioComparado(ms[0], 4, 3), 5);
    });

    test('textoPlacar', () {
      expect(
        textoPlacar([201, 88, 19], 4),
        'Municípios vencidos: A 201 · B 88 · C 19 · Empates: 4',
      );
    });
  });

  group('ComparacaoModel.fromJson', () {
    test('API nova lê municipios/totais/placar/empates', () {
      final m = ComparacaoModel.fromJson({
        'candidatos': [_cand('1'), _cand('2')],
        'municipios': [
          {
            'id_municipio': '2927408',
            'nome': 'Salvador',
            'votos': [10, 7],
            'total': 17,
            'vencedor_idx': 0,
            'empate': false,
            'rotulo_vencedor': 'A',
            'diferenca_lider': 3,
          },
        ],
        'totais': [10, 7],
        'placar': [1, 0],
        'empates': 0,
      });
      expect(m.municipios.single.votos, [10, 7]);
      expect(m.municipios.single.diferencaLider, 3);
      expect(m.placar, [1, 0]);
    });

    test('API antiga deriva de diff_municipios', () {
      final m = ComparacaoModel.fromJson({
        'candidatos': [_cand('1'), _cand('2')],
        'diff_municipios': [
          {
            'id_municipio': '1',
            'nome_municipio': 'X',
            'votos_a': 2,
            'votos_b': 5,
          },
          {
            'id_municipio': '2',
            'nome_municipio': 'Y',
            'votos_a': 4,
            'votos_b': 4,
          },
        ],
      });
      expect(m.municipios.length, 2);
      expect(m.totais, [6, 9]);
      expect(m.placar, [0, 1]);
      expect(m.empates, 1);
    });
  });
}
