import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/dashboard/domain/bloco_painel.dart';
import 'package:gabiflow_mobile/features/dashboard/domain/painel_modelos.dart';
import 'package:gabiflow_mobile/features/dashboard/domain/rotulos_painel.dart';

void main() {
  group('estadoDoBloco', () {
    test('null sem widget = oculto', () {
      expect(
        estadoDoBloco(widgetLiberado: false, bloco: null),
        EstadoBloco.oculto,
      );
    });
    test('null com widget = erro', () {
      expect(
        estadoDoBloco(widgetLiberado: true, bloco: null),
        EstadoBloco.erro,
      );
    });
    test('lista vazia = presente (estado vazio, nao erro)', () {
      expect(
        estadoDoBloco(widgetLiberado: true, bloco: const <int>[]),
        EstadoBloco.presente,
      );
    });
  });

  test('rotulos de atividade iguais aos da web', () {
    expect(rotuloAtividade('create'), 'criou');
    expect(rotuloAtividade('update'), 'atualizou');
    expect(rotuloAtividade('comment'), 'comentou em');
    expect(rotuloAtividade('file'), 'anexou arquivo em');
    expect(rotuloAtividade('status'), 'mudou status de');
    expect(rotuloAtividade('milestone'), 'marcou marco em');
  });

  test('status da demanda agrupa nos 4 estados da web', () {
    expect(rotuloStatusDemanda('nova'), 'Pendente');
    expect(rotuloStatusDemanda('aguardando_retorno'), 'Pendente');
    expect(rotuloStatusDemanda('em_andamento'), 'Em andamento');
    expect(rotuloStatusDemanda('concluida'), 'Concluída');
    expect(rotuloStatusDemanda('cancelada'), 'Cancelada');
  });

  group('PainelDashboard.fromJson', () {
    test('blocos ausentes ficam nulos e widgets respeitados', () {
      final p = PainelDashboard.fromJson({
        'widgets': {'stats': true, 'demands': true},
        'stats': {'activeConstituents': 10, 'openDemands': 3, 'weekEvents': 2},
        'recentDemands': <dynamic>[],
      });
      expect(p.stats!.municipesAtivos, 10);
      expect(p.verba, isNull);
      expect(p.demandasRecentes, isEmpty);
      expect(p.eventos, isNull);
      expect(p.widgets.events, isFalse);
      expect(
        estadoDoBloco(
          widgetLiberado: p.widgets.demands,
          bloco: p.demandasRecentes,
        ),
        EstadoBloco.presente,
      );
    });

    test('verba negativa e paginacao', () {
      final p = PainelDashboard.fromJson({
        'widgets': {'stats': true, 'finances': true, 'geographic': true},
        'budget': {
          'title': 'Saldo',
          'value': '-R\$ 10,00',
          'saldo': -10,
          'negativo': true,
        },
        'geographicDistribution': [
          {'city': 'Salvador', 'count': 5, 'percentage': 50},
        ],
        'geographicPagination': {'page': 1, 'totalPages': 3},
        'recentActivities': [
          {
            'type': 'comment',
            'author': 'Ana',
            'relatedTitle': 'Rua X',
            'relatedId': 7,
          },
        ],
      });
      expect(p.verba!.negativo, isTrue);
      expect(p.paginacaoCidades.temProxima, isTrue);
      expect(p.paginacaoCidades.temAnterior, isFalse);
      expect(p.cidades!.single.cidade, 'Salvador');
      expect(p.atividades!.single.demandaId, 7);
    });
  });
}
