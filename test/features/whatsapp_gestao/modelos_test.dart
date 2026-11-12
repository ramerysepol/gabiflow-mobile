import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/whatsapp_gestao/data/models/campanha_models.dart';
import 'package:gabiflow_mobile/features/whatsapp_gestao/data/models/estatisticas_models.dart';
import 'package:gabiflow_mobile/features/whatsapp_gestao/data/models/gastos_models.dart';

void main() {
  test('Campanha le contagens em texto do Postgres', () {
    final c = Campanha.fromJson({
      'id': 3,
      'nome': 'X',
      'status': 'concluida',
      'total_enviados': '10',
      'taxa_entrega': '85.50',
    });
    expect(c.totalEnviados, 10);
    expect(c.taxaEntrega, 85.5);
  });

  test('RelatorioUso monta as 24 horas e usa o contrato da rota', () {
    final r = RelatorioUso.fromData({
      'periodo': 30,
      'resumo': {'total_mensagens': '5', 'tempo_resposta_min': 4},
      'horarios_pico': [
        {'hora': '9', 'total': '7'},
      ],
      'status_conversas': [
        {'status': 'active', 'total': '2'},
      ],
      'atendentes': [
        {'atendente': 'Ana', 'conversas': '2', 'mensagens_enviadas': '9'},
      ],
    });
    expect(r.totalMensagens, 5);
    expect(r.horasPico.length, 24);
    expect(r.horasPico[9], 7);
    expect(r.status['active'], 2);
    expect(r.atendentes.first.mensagens, 9);
  });

  test('GastosMeta soma categorias por dia e detecta erro', () {
    final g = GastosMeta.fromEnvelope({
      'success': false,
      'error': 'falhou',
      'data': {
        'hasMetaCredentials': true,
        'daily': [
          {'date': '2026-11-01', 'costBRL': 1.5, 'conversations': 2},
          {'date': '2026-11-01', 'costBRL': 0.5, 'conversations': 1},
        ],
      },
    });
    expect(g.dias.single.custoBrl, 2.0);
    expect(g.dias.single.quantidade, 3);
    // O botao so aparece quando a rota diz needsEnabling (contrato do servidor).
    expect(g.podeTentarHabilitar, isFalse);
  });

  test('ResumoHub a partir de /stats', () {
    final r = ResumoHub.fromStats({
      'conversations': {'active': 4, 'waiting': '2'},
      'messages': {'total': 9},
    }, 5);
    expect(
      (r.ativas, r.aguardando, r.mensagensHoje, r.templatesAprovados),
      (4, 2, 9, 5),
    );
  });
}
