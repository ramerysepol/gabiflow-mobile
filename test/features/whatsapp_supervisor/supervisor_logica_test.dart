import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/whatsapp_supervisor/domain/filtros_conversas.dart';
import 'package:gabiflow_mobile/features/whatsapp_supervisor/domain/leitura_json.dart';
import 'package:gabiflow_mobile/features/whatsapp_supervisor/domain/supervisor_logica.dart';

void main() {
  group('formatacao', () {
    test('duracao e minutos', () {
      expect(formatarDuracao(null), '--');
      expect(formatarDuracao(0), '--');
      expect(formatarDuracao(45), '45s');
      expect(formatarDuracao(600), '10min');
      expect(formatarDuracao(7500), '2h 5min');
      expect(formatarDuracao(7200), '2h');
      expect(formatarMinutos(35), '35min');
      expect(formatarMinutos(130), '2h 10min');
      expect(formatarMinutos(120), '2h');
      expect(formatarMinutos(null), '--');
    });

    test('telefone e plural', () {
      expect(formatarTelefone('5571999998888'), '+55 (71) 99999-8888');
      expect(formatarTelefone('557133334444'), '+55 (71) 3333-4444');
      expect(formatarTelefone('123'), '123');
      expect(formatarTelefone(null), '-');
      expect(plural(1, 'conversa', 'conversas'), '1 conversa');
      expect(plural(3, 'conversa', 'conversas'), '3 conversas');
    });

    test('rotulos', () {
      expect(rotuloSentimento('very_negative'), 'Muito negativo');
      expect(rotuloSentimento(null), 'Indefinido');
      expect(tomSentimento('positive'), Tom.bom);
      expect(rotuloStatus('waiting'), 'Aguardando');
      expect(rotuloSla('first_response'), '1ª resposta');
      expect(rotuloAcaoAuditoria('bulk_close'), 'Encerrou em massa');
      expect(rotuloAcaoAuditoria('xyz'), 'xyz');
    });
  });

  group('confirmacoes mostram o impacto', () {
    test('em massa cita a quantidade e o destino', () {
      final t = textoConfirmacaoEmMassa(
        verbo: 'transferir',
        quantidade: 12,
        destino: 'Maria',
      );
      expect(t, contains('12 conversas'));
      expect(t, contains('para Maria'));
      expect(
        textoConfirmacaoEmMassa(verbo: 'encerrar', quantidade: 1),
        contains('1 conversa.'),
      );
    });

    test('auto-encerramento', () {
      expect(
        textoImpactoAutoEncerramento(quantidade: 0, dias: 7, status: 'waiting'),
        'Nenhuma conversa aguardando está parada há 7 dias ou mais.',
      );
      final t = textoImpactoAutoEncerramento(
        quantidade: 3,
        dias: 10,
        status: 'all',
      );
      expect(t, contains('3 conversas'));
      expect(t, contains('serão encerradas'));
      expect(
        textoImpactoAutoEncerramento(quantidade: 1, dias: 2, status: 'active'),
        contains('será encerrada'),
      );
    });

    test('detalhes da auditoria', () {
      expect(resumoDetalhes(null), '');
      expect(
        resumoDetalhes({'reason': 'ferias', 'to_user_name': 'Ana', 'count': 4}),
        'ferias · para Ana · 4 conversas',
      );
    });
  });

  group('leitura_json', () {
    test('numeros vindos como texto', () {
      expect(inteiro('12'), 12);
      expect(inteiro('3.6'), 4);
      expect(inteiro(null, 5), 5);
      expect(inteiroOuNulo(''), isNull);
      expect(decimalOuNulo('4.5'), 4.5);
      expect(booleanoOuNulo('true'), true);
    });

    test('data sem fuso e tratada como UTC', () {
      final a = dataUtc('2026-11-10T12:00:00')!;
      expect(a.toUtc().hour, 12);
      final b = dataUtc('2026-11-10T12:00:00Z')!;
      expect(b.toUtc().hour, 12);
      final c = dataUtc('2026-11-10T12:00:00-03:00')!;
      expect(c.toUtc().hour, 15);
      expect(dataUtc(''), isNull);
    });
  });

  group('FiltrosConversas', () {
    test('query so inclui o que foi definido', () {
      expect(const FiltrosConversas().toQuery(), {'limit': 50, 'offset': 0});
      final f = FiltrosConversas(
        status: 'waiting',
        atendente: 'unassigned',
        busca: ' ana ',
        departamento: 'Saúde',
        de: DateTime(2026, 1, 5),
        sentimento: 'negative',
        prioridade: 0,
        slaEstado: 'breached',
        apenasBot: true,
      );
      expect(f.toQuery(limit: 10, offset: 20), {
        'status': 'waiting',
        'assigned_to': 'unassigned',
        'search': 'ana',
        'department': 'Saúde',
        'from_date': '2026-01-05',
        'sentiment': 'negative',
        'priority': 0,
        'sla_state': 'breached',
        'bot_only': 'true',
        'limit': 10,
        'offset': 20,
      });
      expect(f.avancadosAtivos, 6);
    });

    test('copiar permite limpar campos opcionais', () {
      const f = FiltrosConversas(departamento: 'X', prioridade: 2);
      final g = f.copiar(departamento: null);
      expect(g.departamento, isNull);
      expect(g.prioridade, 2);
      expect(f.copiar(status: 'closed').departamento, 'X');
      expect(
        f == const FiltrosConversas(departamento: 'X', prioridade: 2),
        isTrue,
      );
    });
  });

  group('reabrir', () {
    test('so conversa encerrada e corpo da acao', () {
      expect(podeReabrir('closed'), isTrue);
      expect(podeReabrir('archived'), isTrue);
      expect(podeReabrir('waiting'), isFalse);
      expect(corpoReabrir(), {'action': 'reopen'});
    });
  });
}
