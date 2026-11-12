import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/whatsapp_supervisor/data/models/auditoria_models.dart';
import 'package:gabiflow_mobile/features/whatsapp_supervisor/data/models/conversa_models.dart';
import 'package:gabiflow_mobile/features/whatsapp_supervisor/data/models/detalhe_models.dart';
import 'package:gabiflow_mobile/features/whatsapp_supervisor/data/models/metricas_v2_models.dart';
import 'package:gabiflow_mobile/features/whatsapp_supervisor/data/models/resumo_models.dart';

void main() {
  test('resumo aceita contagens em texto', () {
    final r = ResumoSupervisor.fromJson({
      'metricas': {
        'conversas_ativas': 4,
        'conversas_aguardando': '7',
        'fechadas_hoje': 2,
      },
      'atendentes': [
        {'id': '3', 'nome': 'Ana', 'conversas_ativas': '5'},
      ],
    });
    expect(r.metricas.aguardando, 7);
    expect(r.metricas.ativas, 4);
    expect(r.atendentes.single.id, 3);
    expect(r.atendentes.single.conversasAtivas, 5);
  });

  test('metricas v2', () {
    final m = MetricasV2.fromJson({
      'slaBreached': [
        {
          'conversationId': 9,
          'slaType': 'first_response',
          'department': 'Saúde',
          'overdueMinutes': 75,
          'whatsappPhone': '5571',
        },
      ],
      'sentimentDistribution': [
        {'current_sentiment': 'negative', 'count': 3},
        {'current_sentiment': 'negative', 'count': 1},
      ],
      'departmentPerformance': [
        {
          'department': 'Saúde',
          'active_conversations': 2,
          'avg_rating': '4.5',
          'avg_response_time': 120,
        },
      ],
      'agentPerformance': [
        {'id': 1, 'name': 'Ana', 'sla_met_count': 3, 'sla_missed_count': 1},
        {'id': 2, 'name': 'Bia'},
      ],
      'smartQueue': [
        {'id': 5, 'status': 'waiting', 'wait_minutes': '12.4', 'priority': 3},
      ],
    });
    expect(m.slaViolados.single.atrasoMinutos, 75);
    expect(m.contagemSentimento('negative'), 4);
    expect(m.contagemSentimento('positive'), 0);
    expect(m.departamentos.single.nota, 4.5);
    expect(m.agentes.first.slaPercentual, 75);
    expect(m.agentes.last.slaPercentual, isNull);
    expect(m.fila.single.esperaMinutos, closeTo(12.4, 0.001));
  });

  test('pagina de conversas', () {
    final p = PaginaConversas.fromJson({
      'conversations': [
        {
          'id': 1,
          'whatsapp_phone': '5571',
          'status': 'active',
          'priority': 3,
          'assigned_to': 2,
          'atendente_nome': 'Ana',
          'bot_state': 'x',
          'sla_first_response_met': false,
          'sla_first_response_target': '2020-01-01T00:00:00Z',
          'ultima_mensagem': {
            'text': null,
            'direction': 'inbound',
            'content_type': 'image',
          },
        },
      ],
      'agentCounts': [
        {'id': 2, 'count': 5},
      ],
      'unassignedCount': 3,
      'atendentes': [
        {'id': 2, 'nome': 'Ana'},
      ],
      'pagination': {'total': 120},
    });
    final c = p.conversas.single;
    expect(c.titulo, '5571');
    expect(c.slaViolado, isTrue);
    expect(c.ultima!.previa, '[imagem]');
    expect(c.encerrada, isFalse);
    expect(p.total, 120);
    expect(p.contagemPorAtendente[2], 5);
    expect(p.semAtendente, 3);
    expect(p.atendentes.single.nome, 'Ana');
  });

  test('detalhe com mensagens, notas e transferencias', () {
    final d = DetalheConversa.fromJson({
      'conversation': {
        'id': 1,
        'whatsapp_phone': '5571',
        'status': 'closed',
        'ai_summary': 'resumo',
      },
      'messages': [
        {
          'id': 1,
          'direction': 'inbound',
          'content_type': 'text',
          'text_content': 'oi',
          'created_at': '2026-11-01T10:00:00Z',
        },
        {
          'id': 2,
          'direction': 'outbound',
          'content_type': 'document',
          'media_filename': 'a.pdf',
        },
      ],
      'supervisorNotes': [
        {
          'id': 1,
          'note': 'cuidado',
          'type': 'warning',
          'visible_to_agent': true,
          'supervisor_name': 'Zé',
        },
      ],
      'transferHistory': [
        {'from_user_name': 'A', 'to_user_name': 'B', 'transfer_reason': 'x'},
      ],
    });
    expect(d.conversa.encerrada, isTrue);
    expect(d.conversa.resumoIa, 'resumo');
    expect(d.mensagens.first.conteudo, 'oi');
    expect(d.mensagens.last.conteudo, '[a.pdf]');
    expect(d.mensagensCliente, 1);
    expect(d.mensagensAtendente, 1);
    expect(d.notas.single.tipo, 'warning');
    expect(d.notas.single.visivelAoAtendente, isTrue);
    expect(d.transferencias.single.para, 'B');
  });

  test('auditoria', () {
    final p = PaginaAuditoria.fromJson({
      'actions': [
        {
          'id': 1,
          'action': 'export',
          'supervisor_user_name': 'Zé',
          'conversation_id': null,
          'details': {'rows': 10},
        },
      ],
      'pagination': {'total': 51},
    });
    expect(p.acoes.single.conversaId, isNull);
    expect(p.total, 51);
  });
}
