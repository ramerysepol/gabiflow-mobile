import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/electoral_data/data/models/comparativo_bairro_model.dart';
import 'package:gabiflow_mobile/features/electoral_data/data/models/comparativo_zonas_model.dart';
import 'package:gabiflow_mobile/features/electoral_data/data/services/secoes_xlsx_abas.dart';
import 'package:gabiflow_mobile/features/electoral_data/domain/comparativo_logica.dart';

SecaoComparativoItem sec(String z, String s, int a, int b) =>
    SecaoComparativoItem(
      zona: z,
      secao: s,
      local: 'L$s',
      endereco: 'E$s',
      votosA: a,
      votosB: b,
    );

void main() {
  group('analisarVotos', () {
    test('2 candidatos: vencedor e diferença assinada', () {
      final r = analisarVotos([10, 4]);
      expect(r.vencedor, 0);
      expect(r.diferenca, 6);
      expect(analisarVotos([3, 9]).vencedor, 1);
      expect(analisarVotos([3, 9]).diferenca, -6);
    });

    test('2 candidatos empatados com votos', () {
      final r = analisarVotos([5, 5]);
      expect(r.vencedor, isNull);
      expect(r.empatados, [0, 1]);
      expect(rotuloEmpate(r.empatados), 'Empate A/B');
    });

    test('todos zerados: sem vencedor nem empate', () {
      final r = analisarVotos([0, 0, 0]);
      expect(r.vencedor, isNull);
      expect(r.temEmpate, isFalse);
    });

    test('3+: vencedor e margem sobre o segundo', () {
      final r = analisarVotos([2, 9, 5, 1]);
      expect(r.vencedor, 1);
      expect(r.diferenca, 4);
      expect(r.empatados, isEmpty);
    });

    test('3+: empate na liderança entre B e C', () {
      final r = analisarVotos([1, 7, 7]);
      expect(r.vencedor, isNull);
      expect(r.diferenca, 0);
      expect(rotuloEmpate(r.empatados), 'Empate B/C');
    });
  });

  group('agruparPorZona', () {
    final secoes = [
      sec('2', '1', 10, 0),
      sec('1', '5', 3, 3),
      sec('1', '6', 0, 0),
      sec('2', '2', 0, 4),
    ];

    test('totaliza e ordena por votos desc', () {
      final z = agruparPorZona(secoes);
      expect(z.map((e) => e.zona), ['2', '1']);
      expect(z[0].votosA, 10);
      expect(z[0].votosB, 4);
      expect(z[0].soA, 1);
      expect(z[0].soB, 1);
      expect(z[1].ambos, 1);
      expect(z[1].nenhum, 1);
      expect(z[1].qtdSecoes, 2);
    });

    test('empate de votos desempata pelo número da zona', () {
      final z = agruparPorZona([sec('10', '1', 5, 0), sec('9', '1', 5, 0)]);
      expect(z.map((e) => e.zona), ['9', '10']);
    });

    test('contarZonas', () => expect(contarZonas(secoes), 2));
  });

  group('modelos', () {
    test('bairros com 3 candidatos e fallback votosA/votosB', () {
      final m = BairrosComparativoModel.fromJson({
        'candidatos': {
          'a': {'sequencial': '1', 'nomeUrna': 'A'},
          'b': {'sequencial': '2', 'nomeUrna': 'B'},
          'todos': [
            {'sequencial': '1', 'nomeUrna': 'A'},
            {'sequencial': '2', 'nomeUrna': 'B'},
            {'sequencial': '3', 'nomeUrna': 'C'},
          ],
        },
        'bairros': [
          {
            'bairro': 'X',
            'votosA': 1,
            'votosB': 2,
            'votos': [1, 2, 3],
            'secoes': 4,
          },
        ],
        'totais': {
          'votosA': 1,
          'votosB': 2,
          'votos': [1, 2, 3],
          'bairros': 1,
          'secoes': 4,
        },
      });
      expect(m.candidatos.length, 3);
      expect(m.bairros.first.votos, [1, 2, 3]);
      expect(m.totalVotosB, 2);

      final legado = BairroComparativoItem.fromJson({
        'bairro': 'Y',
        'votosA': 5,
        'votosB': 1,
        'secoes': 2,
      });
      expect(legado.votos, [5, 1]);
    });

    test('zonas', () {
      final m = ZonasComparativoModel.fromJson({
        'candidatos': {
          'a': {'sequencial': '1'},
          'b': {'sequencial': '2'},
        },
        'zonas': [
          {
            'zona': '7',
            'votos': [3, 4],
            'secoes': 2,
            'bairros': [
              {
                'bairro': 'X',
                'votos': [3, 4],
                'secoes': 2,
              },
            ],
          },
        ],
        'totais': {
          'votos': [3, 4],
          'zonas': 1,
          'bairros': 1,
          'secoes': 2,
        },
      });
      expect(m.candidatos.length, 2);
      expect(m.zonas.first.bairros.first.bairro, 'X');
      expect(m.totalZonas, 1);
    });
  });

  group('abas do Excel', () {
    final m = SecoesComparativoModel.fromJson({
      'candidatos': {
        'a': {
          'sequencial': '1',
          'nomeUrna': 'Ana',
          'partido': 'P1',
          'numero': '11',
          'cargo': 'V',
        },
        'b': {
          'sequencial': '2',
          'nomeUrna': 'Beto',
          'partido': 'P2',
          'numero': '22',
          'cargo': 'V',
        },
      },
      'secoes': [
        {
          'zona': '1',
          'secao': '5',
          'local': 'Escola',
          'endereco': 'Rua',
          'votosA': 3,
          'votosB': 2,
        },
        {
          'zona': '2',
          'secao': '9',
          'local': 'Quadra',
          'endereco': 'Av',
          'votosA': 10,
          'votosB': 0,
        },
      ],
      'totais': {
        'votosA': 13,
        'votosB': 2,
        'secoes': 2,
        'secoesComAmbos': 1,
        'secoesSoA': 1,
        'secoesSoB': 0,
        'secoesSemNenhum': 0,
      },
    });

    test('três abas na ordem da web', () {
      final abas = montarAbasSecoes(
        m: m,
        bairro: 'Centro',
        municipio: 'Salvador',
        ano: 2024,
      );
      expect(abas.map((a) => a.nome), ['Resumo', 'Por zona', 'Seções']);
      expect(abas[0].linhas.first, ['Candidato A', 'Ana · P1 11 · V']);
      expect(
        abas[0].linhas.any((l) => l[0] == 'Ano da eleição' && l[1] == 2024),
        isTrue,
      );
    });

    test('por zona: totais por zona e linha de total', () {
      final z = montarAbasSecoes(
        m: m,
        bairro: 'Centro',
        municipio: 'Salvador',
        ano: 2024,
      )[1];
      expect(z.colunas.length, 9);
      expect(z.linhas.first, [2, 1, 10, 0, 10, 1, 0, 0, 0]);
      expect(z.linhaTotais, ['Total', 2, 13, 2, 11, 1, 0, 1, 0]);
    });

    test('seções: diferença e total', () {
      final s = montarAbasSecoes(
        m: m,
        bairro: 'Centro',
        municipio: 'Salvador',
        ano: 2024,
      )[2];
      expect(s.linhas.first, [1, 5, 'Escola', 'Rua', 3, 2, 1]);
      expect(s.linhaTotais!.last, 11);
    });

    test('zona filtrada aparece no resumo; nome do arquivo', () {
      final r = montarAbasSecoes(
        m: m,
        bairro: 'Centro',
        municipio: 'S',
        ano: 2024,
        zonaFiltrada: '7',
      )[0];
      expect(r.linhas.any((l) => l[0] == 'Zona filtrada'), isTrue);
      expect(
        nomeArquivoSecoes('São Caetano', 2024),
        'comparativo-bairro-sao-caetano-2024.xlsx',
      );
    });
  });
}
