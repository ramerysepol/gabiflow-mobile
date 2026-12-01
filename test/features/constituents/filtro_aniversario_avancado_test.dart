import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/constituents/domain/aniversario_avancado.dart';
import 'package:gabiflow_mobile/features/constituents/domain/filtro_avancado.dart';

FiltroAvancado _aniv(String op, String valor, {String id = '1'}) =>
    FiltroAvancado(id: id, campo: 'birthday', operador: op, valor: valor);

void main() {
  group('campo Aniversário (dia/mês)', () {
    test('mesmos operadores do servidor', () {
      final cfg = campoFiltroPorNome('birthday')!;
      expect(cfg.rotulo, 'Aniversário (dia/mês)');
      expect(cfg.tipo, TipoCampoFiltro.diaMes);
      expect(cfg.operadores, ['equals', 'between', 'is_empty', 'is_not_empty']);
      expect(rotulosOperador['between'], 'Intervalo');
    });

    test('intervalo vai ao servidor como "DD/MM|DD/MM"', () {
      final json = montarFiltrosJson([
        _aniv('between', juntarIntervalo('20/12', '10/01')),
      ]);
      expect(json.single, {
        'id': '1',
        'field': 'birthday',
        'operator': 'between',
        'value': '20/12|10/01',
      });
    });

    test('lê de volta o filtro salvo e descreve o intervalo', () {
      final lidos = lerFiltrosJson([
        {
          'id': 'a',
          'field': 'birthday',
          'operator': 'between',
          'value': '20/12|10/01',
        },
      ]);
      expect(lidos.single.valor, '20/12|10/01');
      expect(
        lidos.single.descricao(),
        'Aniversário (dia/mês) intervalo "20/12 a 10/01"',
      );
      expect(
        _aniv('equals', '12/11').descricao(),
        'Aniversário (dia/mês) é igual a "12/11"',
      );
    });

    test('separar e juntar', () {
      expect(separarIntervalo('20/12|10/01'), ('20/12', '10/01'));
      expect(separarIntervalo('20/12'), ('20/12', ''));
      expect(juntarIntervalo('', ''), '');
      expect(juntarIntervalo('', '10/01'), '|10/01');
    });

    test('intervalo sem as duas datas não conta como condição', () {
      expect(_aniv('between', juntarIntervalo('', '')).valido, isFalse);
      expect(montarFiltrosJson([_aniv('between', '')]), isEmpty);
    });

    test('trocar igual ↔ intervalo limpa o valor; outros campos não', () {
      final f = _aniv('equals', '12/11').comOperador('between');
      expect(f.operador, 'between');
      expect(f.valor, '');
      final cidade = const FiltroAvancado(
        id: '2',
        campo: 'city',
        operador: 'equals',
        valor: 'Salvador',
      ).comOperador('contains');
      expect(cidade.valor, 'Salvador');
    });
  });

  group('validação', () {
    test('aceita igual, 29/02 e intervalo virando o ano', () {
      expect(erroCondicaoAniversario(_aniv('equals', '12/11')), isNull);
      expect(erroCondicaoAniversario(_aniv('equals', '29/02')), isNull);
      expect(erroCondicaoAniversario(_aniv('between', '20/12|10/01')), isNull);
      expect(erroCondicaoAniversario(_aniv('is_empty', '')), isNull);
    });

    test('dia que não existe tem mensagem clara', () {
      expect(
        erroCondicaoAniversario(_aniv('equals', '31/02')),
        'A data 31/02 não existe. Confira o dia e o mês.',
      );
      expect(
        erroCondicaoAniversario(_aniv('between', '20/12|31/04')),
        'Aniversário: A data 31/04 não existe. Confira o dia e o mês.',
      );
    });

    test('intervalo pela metade e formato errado', () {
      const metade = 'Informe as duas datas do intervalo (de e até).';
      expect(erroCondicaoAniversario(_aniv('between', '20/12|')), metade);
      expect(erroCondicaoAniversario(_aniv('between', '|10/01')), metade);
      expect(erroCondicaoAniversario(_aniv('between', '1|2|3')), metade);
      expect(
        erroCondicaoAniversario(_aniv('equals', '12')),
        contains('formato dd/MM'),
      );
    });

    test('primeiro erro só entre as condições aplicáveis', () {
      expect(
        primeiroErroAniversario([
          const FiltroAvancado(
            id: 'c',
            campo: 'city',
            operador: 'equals',
            valor: '31/02',
          ),
          _aniv('between', '', id: 'vazia'),
          _aniv('equals', '30/02', id: 'x'),
        ]),
        'A data 30/02 não existe. Confira o dia e o mês.',
      );
      expect(primeiroErroAniversario([_aniv('equals', '01/01')]), isNull);
    });
  });
}
