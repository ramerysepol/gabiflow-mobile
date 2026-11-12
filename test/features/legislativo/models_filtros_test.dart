import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/legislativo/data/models/alerta_painel_model.dart';
import 'package:gabiflow_mobile/features/legislativo/data/models/detalhe_model.dart';
import 'package:gabiflow_mobile/features/legislativo/data/models/filtros.dart';
import 'package:gabiflow_mobile/features/legislativo/data/models/sessao_model.dart';

void main() {
  group('ProposicaoFiltros', () {
    test('toQuery usa os nomes da API e omite vazios', () {
      const f = ProposicaoFiltros(
        q: ' saúde ',
        situacaoGrupo: 'tramitando',
        ano: 2026,
        monitoradoId: 3,
      );
      expect(f.toQuery(pagina: 2, limite: 20), {
        'q': 'saúde',
        'situacao_grupo': 'tramitando',
        'ano': 2026,
        'monitorado_id': 3,
        'pagina': 2,
        'limite': 20,
      });
      expect(const ProposicaoFiltros().toQuery(), {'pagina': 1, 'limite': 20});
      expect(f.ativos, 3);
    });

    test('daQuery e igualdade', () {
      final f = ProposicaoFiltros.daQuery({
        'situacao_grupo': 'aprovada',
        'ano': '2026',
        'x': 'y',
      });
      expect(f.situacaoGrupo, 'aprovada');
      expect(f.ano, 2026);
      expect(f, const ProposicaoFiltros(situacaoGrupo: 'aprovada', ano: 2026));
      expect(f.copyWith(ano: () => null).ano, isNull);
    });
  });

  test('AlertaFiltros', () {
    expect(const AlertaFiltros().toQuery(), {'pagina': 1, 'limite': 30});
    expect(
      const AlertaFiltros(lido: FiltroLido.naoLidos, tipo: 'pauta').toQuery(),
      {'lido': 0, 'tipo': 'pauta', 'pagina': 1, 'limite': 30},
    );
    expect(AlertaFiltros.daQuery({'lido': '0'}).lido, FiltroLido.naoLidos);
    expect(AlertaFiltros.daQuery({'lido': '1'}).lido, FiltroLido.lidos);
    expect(AlertaFiltros.daQuery({}).lido, FiltroLido.todos);
  });

  test('ProposicaoDetalhe.fromJson le abas e tolera campos ausentes', () {
    final d = ProposicaoDetalhe.fromJson({
      'id': 5,
      'identificacao': 'PL 10/2026',
      'ementa': 'Dispõe',
      'relacao': 'autor',
      'origem': 'link',
      'situacaoGrupo': 'tramitando',
      'palavrasChave': ['a', 'b'],
      'idExterno': '99',
      'tramitacoes': [
        {
          'id': 1,
          'proposicaoId': 5,
          'data': '2026-11-05T00:00:00.000Z',
          'descricao': 'Lida',
        },
      ],
      'votacoes': [
        {
          'id': 2,
          'votosSim': 10,
          'votosNao': 2,
          'votosAbstencao': 1,
          'resultado': 'aprovada',
          'votoParlamentar': 'sim',
        },
      ],
      'pautas': [
        {
          'sessaoId': 9,
          'data': '2026-11-12T00:00:00.000Z',
          'tipo': 'deliberativa',
          'ordem': 3,
        },
      ],
      'projeto': {'id': 4, 'titulo': 'Projeto', 'status': 'protocolado'},
    });
    expect(d.proposicao.sincronizavel, isTrue);
    expect(d.proposicao.palavrasChave, ['a', 'b']);
    expect(d.tramitacoes.single.descricao, 'Lida');
    expect(d.votacoes.single.placar, '10 sim · 2 não · 1 abst.');
    expect(d.pautas.single.data, '2026-11-12');
    expect(d.projetoId, 4);
    expect(ProposicaoDetalhe.ehDetalhe({'tramitacoes': <Object>[]}), isTrue);
    expect(ProposicaoDetalhe.ehDetalhe({'id': 1}), isFalse);
    final vazio = ProposicaoDetalhe.fromJson(const {});
    expect(vazio.projetoId, isNull);
    expect(vazio.proposicao.situacaoGrupo, 'desconhecida');
  });

  test('Sessao, briefing e painel', () {
    final s = SessaoDetalhe.fromJson({
      'id': 3,
      'data': '2026-11-11',
      'hora': '14:00',
      'tipo': 'deliberativa',
      'contagens': {'itens': 4, 'doParlamentar': 1, 'deMonitorado': 2},
      'itens': [
        {
          'id': 1,
          'ordem': 1,
          'identificacao': 'PL 1/2026',
          'proposicaoId': 8,
          'doParlamentar': true,
          'proposicao': {'relacao': 'autor', 'situacaoGrupo': 'tramitando'},
        },
      ],
      'briefing': {
        'status': 'pronto',
        'resumoGeral': 'ok',
        'itens': [
          {
            'pautaItemId': 1,
            'identificacao': 'PL 1/2026',
            'resumo': 'r',
            'posicao': 'favoravel',
            'justificativa': 'j',
            'riscos': ['a'],
            'editadoEm': '2026-11-11T10:00:00Z',
          },
        ],
      },
    });
    expect(s.sessao.contagens.doParlamentar, 1);
    expect(s.itens.single.relacao, 'autor');
    expect(s.briefing!.pronto, isTrue);
    expect(s.briefing!.itens.single.editado, isTrue);

    final p = PainelLegislativo.fromJson({
      'kpis': {
        'emTramitacao': 10,
        'aprovadasNoAno': 2,
        'tramitadasSemana': 3,
        'alertasNaoLidos': 4,
      },
      'sync': {'configurada': true, 'ultimaEm': '2026-11-11T10:00:00Z'},
      'ultimasTramitacoes': [
        {
          'id': 1,
          'proposicaoId': 5,
          'identificacao': 'PL 1/2026',
          'descricao': 'x',
        },
      ],
      'emendasTerceirosRecentes': [
        {'id': 1, 'nomeAutor': 'FULANO', 'valorEmpenhado': '1500.5'},
      ],
    });
    expect(p.kpis.alertasNaoLidos, 4);
    expect(p.sync.configurada, isTrue);
    expect(p.ultimasTramitacoes.single.identificacao, 'PL 1/2026');
    expect(p.emendasTerceiros.single.valorEmpenhado, 1500.5);
    expect(p.proximasSessoes, isEmpty);
  });

  test('Alerta.comLido e PaginaAlertas', () {
    final pg = PaginaAlertas.fromJson({
      'items': [
        {
          'id': 1,
          'tipo': 'pauta',
          'titulo': 't',
          'lido': false,
          'sessaoId': 2,
          'proposicao': {'id': 3, 'identificacao': 'PL 3/2026'},
        },
      ],
      'total': 1,
      'naoLidos': 1,
    });
    final a = pg.items.single;
    expect(a.identificacao, 'PL 3/2026');
    expect(a.comLido(true).lido, isTrue);
    expect(a.comLido(true).lidoEm, isNotNull);
    expect(a.comLido(true).comLido(false).lidoEm, isNull);
    expect(pg.naoLidos, 1);
  });
}
