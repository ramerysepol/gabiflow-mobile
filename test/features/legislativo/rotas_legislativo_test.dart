import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/core/services/push_filtro.dart';
import 'package:gabiflow_mobile/features/legislativo/domain/rotas_legislativo.dart';

void main() {
  group('rotaDoApp', () {
    test('converte rotas do servidor e da web', () {
      expect(
        rotaDoApp('/legislativo/proposicoes/12'),
        '/home/legislativo/proposicoes/12',
      );
      expect(
        rotaDoApp('/dashboard/legislativo/sessoes/3'),
        '/home/legislativo/sessoes/3',
      );
      expect(rotaDoApp('/legislativo/alertas'), '/home/legislativo/alertas');
      expect(rotaDoApp('/legislativo'), '/home/legislativo');
      expect(
        rotaDoApp(
          'https://x.gabiflow.com.br/dashboard/legislativo/proposicoes/7',
        ),
        '/home/legislativo/proposicoes/7',
      );
    });

    test('preserva query das listas', () {
      expect(
        rotaDoApp(
          '/dashboard/legislativo/proposicoes?situacao_grupo=tramitando',
        ),
        '/home/legislativo/proposicoes?situacao_grupo=tramitando',
      );
    });

    test('fase B: monitorados, configuracao e cadastro', () {
      expect(
        rotaDoApp('/dashboard/legislativo/monitorados/4'),
        '/home/legislativo/monitorados/4',
      );
      expect(
        rotaDoApp('/dashboard/legislativo/monitorados?aba=emendas'),
        '/home/legislativo/monitorados?aba=emendas',
      );
      expect(
        rotaDoApp('/legislativo/configuracao'),
        '/home/legislativo/configuracao',
      );
      expect(
        rotaDoApp('/dashboard/legislativo/proposicoes/nova'),
        '/home/legislativo/proposicoes/nova',
      );
      expect(rotaDoApp('/legislativo/monitorados/abc'), isNull);
    });

    test('telas que nao existem ou invalidas viram nulo', () {
      expect(rotaDoApp('/legislativo/proposicoes/abc'), isNull);
      expect(rotaDoApp('/demandas/1'), isNull);
      expect(rotaDoApp(''), isNull);
      expect(rotaDoApp(null), isNull);
    });
  });

  group('rotaDoAlerta', () {
    test('usa urlInterna quando existe tela', () {
      expect(
        rotaDoAlerta(urlInterna: '/legislativo/sessoes/9', proposicaoId: 1),
        '/home/legislativo/sessoes/9',
      );
    });

    test('cai para proposicao e depois sessao', () {
      expect(
        rotaDoAlerta(
          urlInterna: '/dashboard/legislativo/monitorados/2',
          proposicaoId: 5,
        ),
        '/home/legislativo/monitorados/2',
      );
      expect(
        rotaDoAlerta(
          urlInterna: '/dashboard/legislativo/outra',
          proposicaoId: 5,
        ),
        '/home/legislativo/proposicoes/5',
      );
      expect(rotaDoAlerta(sessaoId: 8), '/home/legislativo/sessoes/8');
      expect(rotaDoAlerta(urlInterna: '/legislativo/outra'), isNull);
    });
  });

  group('push do legislativo', () {
    test('destinoDoPayload + rotaDoDestino abrem a tela certa', () {
      final dest = destinoDoPayload({
        'modulo': 'legislativo',
        'tipo': 'tramitacao',
        'rota': '/legislativo/proposicoes/42',
      });
      expect(
        rotaDoDestino(dest, rotaLista: '/home/atendimento'),
        '/home/legislativo/proposicoes/42',
      );
    });

    test('rota sem tela vira o painel', () {
      final dest = destinoDoPayload({
        'modulo': 'legislativo',
        'rota': '/legislativo/outra',
      });
      expect(
        rotaDoDestino(dest, rotaLista: '/home/atendimento'),
        '/home/legislativo',
      );
      final sem = destinoDoPayload({'modulo': 'legislativo'});
      expect(
        rotaDoDestino(sem, rotaLista: '/home/atendimento'),
        '/home/legislativo',
      );
    });

    test('nao altera whatsapp nem demandas', () {
      expect(destinoDoPayload({'conversationId': '15'}), '15');
      expect(
        rotaDoDestino('15', rotaLista: '/home/atendimento'),
        '/home/atendimento/chat/15',
      );
      expect(destinoDoPayload({'tipo': 'demanda', 'demandaId': '3'}), 'd:3');
      expect(
        rotaDoDestino('d:3', rotaLista: '/home/atendimento'),
        '/home/demands/3',
      );
      expect(
        rotaDoDestino('atrasadas', rotaLista: '/x'),
        '/home/demands?atrasadas=1',
      );
    });
  });
}
