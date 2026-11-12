import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/whatsapp_gestao/data/models/estatisticas_models.dart';
import 'package:gabiflow_mobile/features/whatsapp_gestao/domain/departamento_logica.dart';

void main() {
  test('membro indisponível é lido e reenviado ao salvar', () {
    final d = Departamento.fromJson({
      'id': 1,
      'name': 'A',
      'members': [
        {'user_id': 1, 'name': 'Ana', 'is_available': false},
        {'user_id': 2, 'name': 'Bia'},
      ],
    });
    expect(d.membros[0].disponivel, isFalse);
    expect(d.membros[1].disponivel, isTrue);
    final alt = d.membros[0].comDisponivel(true).comSupervisor(true);
    expect(alt.toJson(), {
      'user_id': 1,
      'is_supervisor': true,
      'is_available': true,
    });
    expect(d.membros[0].toJson()['is_available'], false);
  });

  test('estatísticas: novos campos e tolerância a ausência', () {
    final s = Estatisticas.fromData({
      'resumo': {'mensagens_bot': 7, 'media_mensagens_por_conversa': '3.5'},
      'graficos': {
        'conversas_por_hora': [
          {'hora': 9, 'dia_semana': 1, 'total': '4'},
          {'hora': 30, 'dia_semana': 1, 'total': 1},
        ],
      },
      'atendentes': [
        {
          'nome': 'Ana',
          'total_conversas': 10,
          'conversas_fechadas': 8,
          'mensagens_enviadas': 50,
          'tempo_resposta_medio': 90,
        },
        {'nome': 'Bia'},
      ],
    });
    expect(s.r('mensagens_bot'), 7);
    expect(s.r('media_mensagens_por_conversa'), 3.5);
    expect(s.conversasPorHora.single.total, 4);
    expect(s.atendentes[0].taxaResolucao, 80);
    expect(s.atendentes[0].mensagensEnviadas, 50);
    expect(s.atendentes[0].tempoRespostaSegundos, 90);
    expect(s.atendentes[1].taxaResolucao, 0);
    expect(Estatisticas.fromData({}).conversasPorHora, isEmpty);
  });
}
