import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/projetos_lei/domain/gerar_leve_logica.dart';
import 'package:gabiflow_mobile/features/projetos_lei/domain/tramitacao_oficial.dart';

void main() {
  group('gerar proposicao leve', () {
    test('tipo sugerido segue o Motor', () {
      expect(
        tipoLeveSugerido({'tipo_recomendado': 'Requerimento'}),
        'Requerimento_Informacao',
      );
      expect(tipoLeveSugerido({'tipo_recomendado': 'Indicacao'}), 'Indicacao');
      expect(tipoLeveSugerido(null), 'Indicacao');
      expect(tiposLevesProjeto.length, 8);
    });

    test('rotulo do botao', () {
      expect(
        rotuloGerarComo({'tipo_recomendado': 'PL'}),
        'Gerar como Indicação',
      );
      expect(
        rotuloGerarComo({'tipo_recomendado': 'Mocao'}),
        'Gerar como Moção',
      );
      expect(
        rotuloGerarComo({'tipo_recomendado': 'Requerimento'}),
        'Gerar como Requerimento',
      );
    });

    test('corpo do pedido', () {
      final c = corpoProposicaoLeve(
        tema: ' Saude ',
        descricao: 'Texto',
        esfera: 'estadual',
        tipo: 'Indicacao',
        ideiaId: 7,
        analise: {'tipo_recomendado': 'Indicacao', 'mensagem_assessor': 'm'},
      );
      expect(c['tema'], 'Saude');
      expect(c['ideia_legislativa_id'], 7);
      expect((c['analise_motor'] as Map)['mensagem_assessor'], 'm');
      expect(
        corpoProposicaoLeve(
          tema: 't',
          descricao: '',
          esfera: 'federal',
          tipo: 'Indicacao',
        ).containsKey('analise_motor'),
        isFalse,
      );
    });

    test('resposta', () {
      final g = ProposicaoLeveGerada.fromJson({
        'titulo': 'T',
        'ementa': 'E',
        'projeto_id': '12',
        'aviso_similar': '',
      });
      expect(g.projetoId, 12);
      expect(g.avisoSimilar, isNull);
    });
  });

  group('tramitacao oficial', () {
    test('ordena, limita a 5 e escolhe descricao', () {
      final t = TramitacaoOficial.fromJson({
        'identificacao': 'PL 1/2026',
        'situacao': 'Em tramitação',
        'orgaoAtual': 'CCJ',
        'tramitacoes': [
          for (var i = 1; i <= 7; i++)
            {
              'data': '2026-01-0$i',
              'descricao': i == 7 ? null : 'd$i',
              'despacho': 'x$i',
            },
        ],
      });
      expect(t.ultimas.length, 5);
      expect(t.ultimas.first.data, '2026-01-07');
      expect(t.ultimas.first.descricao, 'x7');
      expect(t.orgaoAtual, 'CCJ');
      expect(t.pendenteVinculo, isFalse);
    });

    test('data e resumo', () {
      expect(dataCurta('2026-11-05T00:00:00Z'), '05/11/2026');
      expect(dataCurta(null), '—');
      expect(resumirTexto('a' * 200, 10), '${'a' * 10}…');
    });
  });
}
