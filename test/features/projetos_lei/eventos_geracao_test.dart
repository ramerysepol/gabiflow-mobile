import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/projetos_lei/domain/eventos_geracao.dart';

String _ev(Map<String, dynamic> m) => jsonEncode(m);

void main() {
  group('LeitorSse', () {
    test('junta pedacos cortados e ignora keepalive', () {
      final l = LeitorSse();
      expect(l.alimentar('data: {"a":1}\n\n: keepalive 1\n\ndata: {"b"'), [
        '{"a":1}',
      ]);
      expect(l.alimentar(':2}\n\n'), ['{"b":2}']);
    });

    test('aceita CRLF', () {
      expect(LeitorSse().alimentar('data: {"x":1}\r\n\r\n'), ['{"x":1}']);
    });
  });

  group('interpretarEvento', () {
    test('invalido vira nulo', () {
      expect(interpretarEvento('nao json'), isNull);
      expect(interpretarEvento('{"foo":1}'), isNull);
    });

    test('le agente, mensagem e timestamp', () {
      final e = interpretarEvento(
        _ev({
          'type': 'agent_start',
          'agent': 'drafter',
          'message': 'Redigindo',
          'timestamp': 1700000000000,
        }),
      )!;
      expect(e.tipo, 'agent_start');
      expect(e.agente, AgenteId.drafter);
      expect(e.instante, isNotNull);
    });
  });

  group('aplicarEvento', () {
    ProgressoGeracao aplicar(List<Map<String, dynamic>> evs) {
      var p = const ProgressoGeracao();
      for (final m in evs) {
        p = aplicarEvento(p, interpretarEvento(_ev(m))!);
      }
      return p;
    }

    StatusAgente st(ProgressoGeracao p, AgenteId id) =>
        p.agentes.firstWhere((a) => a.id == id).status;

    test('start e complete mudam o status do agente', () {
      var p = aplicar([
        {'type': 'agent_start', 'agent': 'researcher', 'message': 'Buscando'},
      ]);
      expect(st(p, AgenteId.researcher), StatusAgente.executando);
      expect(st(p, AgenteId.drafter), StatusAgente.pendente);
      p = aplicarEvento(
        p,
        interpretarEvento(
          _ev({'type': 'agent_complete', 'agent': 'researcher'}),
        )!,
      );
      expect(st(p, AgenteId.researcher), StatusAgente.concluido);
      expect(p.log, ['Buscando']);
    });

    test('motor_bloqueio marca erro e guarda a analise', () {
      final p = aplicar([
        {'type': 'motor_start', 'agent': 'motor'},
        {
          'type': 'motor_bloqueio',
          'message': 'Vicio',
          'data': {'selo': 'vermelho'},
        },
        {'type': 'pipeline_error', 'message': 'Bloqueado'},
      ]);
      expect(st(p, AgenteId.motor), StatusAgente.erro);
      expect(p.bloqueio?['selo'], 'vermelho');
      expect(p.erro, 'Bloqueado');
      expect(p.concluido, isFalse);
    });

    test('pipeline_complete guarda o resultado', () {
      final p = aplicar([
        {
          'type': 'pipeline_complete',
          'data': {'html': '<p/>', 'projeto': <String, dynamic>{}},
        },
      ]);
      expect(p.concluido, isTrue);
      expect(p.resultado?['html'], '<p/>');
    });

    test('eventos de progresso so entram no log', () {
      final p = aplicar([
        {'type': 'agent_thinking', 'agent': 'drafter', 'message': 'Pensando'},
      ]);
      expect(st(p, AgenteId.drafter), StatusAgente.pendente);
      expect(p.log, ['Pensando']);
    });
  });
}
