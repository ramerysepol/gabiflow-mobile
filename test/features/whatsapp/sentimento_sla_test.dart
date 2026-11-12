import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/whatsapp/data/models/atendimento_info.dart';
import 'package:gabiflow_mobile/features/whatsapp/domain/sentimento_visual.dart';
import 'package:gabiflow_mobile/features/whatsapp/domain/sla_atendimento.dart';

void main() {
  group('sentimento', () {
    test('rotulos, desconhecido cai em neutro, ausente nao renderiza', () {
      expect(sentimentoVisual('positive')!.label, 'Positivo');
      expect(sentimentoVisual('very_negative')!.label, 'Muito negativo');
      expect(sentimentoVisual('xyz')!.label, 'Neutro');
      expect(sentimentoVisual(null), isNull);
      expect(sentimentoVisual(''), isNull);
    });

    test('seta e score', () {
      expect(setaTrajetoria('improving'), '↗');
      expect(setaTrajetoria('worsening'), '↘');
      expect(setaTrajetoria(null), '→');
      expect(formatarScoreSentimento(0.724), '+0.72');
      expect(formatarScoreSentimento(-0.45), '-0.45');
      expect(formatarScoreSentimento(null), 'N/A');
    });
  });

  group('SLA', () {
    final agora = DateTime(2026, 11, 11, 10, 0, 0);

    test('1a resposta pendente tem prioridade e conta o restante', () {
      final a = calcularSlaAtivo(
        SlaMetas(
          primeiraRespostaMeta: agora.add(const Duration(minutes: 20)),
          resolucaoMeta: agora.add(const Duration(hours: 4)),
        ),
        agora,
      )!;
      expect(a.rotulo, '1ª Resp');
      expect(a.violado, isFalse);
      expect(formatarRestanteSla(a.restante), '20:00');
      expect(nivelCorSla(a), 0); // 20/30 > 50%
    });

    test('1a resposta cumprida passa para resolucao (formato horas)', () {
      final a = calcularSlaAtivo(
        SlaMetas(
          primeiraRespostaMeta: agora.subtract(const Duration(minutes: 5)),
          primeiraRespostaCumprida: true,
          resolucaoMeta: agora.add(const Duration(hours: 1, minutes: 5)),
        ),
        agora,
      )!;
      expect(a.rotulo, 'Resolução');
      expect(formatarRestanteSla(a.restante), '1h 05m');
    });

    test('violado: negativo, vermelho e pulsando', () {
      final a = calcularSlaAtivo(
        SlaMetas(
          primeiraRespostaMeta: agora.subtract(const Duration(seconds: 90)),
        ),
        agora,
      )!;
      expect(a.violado, isTrue);
      expect(a.pulsar, isTrue);
      expect(nivelCorSla(a), 2);
      expect(formatarRestanteSla(a.restante), '01:30');
    });

    test('faixas de cor por porcentagem restante', () {
      SlaAtivo com(int minRestantes) => calcularSlaAtivo(
        SlaMetas(
          primeiraRespostaMeta: agora.add(Duration(minutes: minRestantes)),
        ),
        agora,
      )!;
      expect(nivelCorSla(com(10)), 1); // 33%
      expect(nivelCorSla(com(5)), 2); // 16%
    });

    test('todas cumpridas e sem metas', () {
      final ok = SlaMetas(
        primeiraRespostaMeta: agora,
        primeiraRespostaCumprida: true,
        resolucaoMeta: agora,
        resolucaoCumprida: true,
      );
      expect(ok.todasCumpridas, isTrue);
      expect(calcularSlaAtivo(ok, agora), isNull);
      expect(const SlaMetas().temMetas, isFalse);
      expect(const SlaMetas().todasCumpridas, isFalse);
    });
  });

  group('AtendimentoInfo.fromJson', () {
    test('le camelCase do payload da conversa', () {
      final i = AtendimentoInfo.fromJson({
        'protocolNumber': '2026-1',
        'currentSentiment': 'negative',
        'sentimentScore': -0.4,
        'sentimentTrajectory': 'worsening',
        'slaFirstResponseTarget': '2026-11-11T13:00:00.000Z',
        'slaFirstResponseMet': false,
      });
      expect(i.protocolo, '2026-1');
      expect(i.sentimento, 'negative');
      expect(i.sentimentoScore, -0.4);
      expect(i.sla.primeiraRespostaMeta, isNotNull);
      expect(i.sla.primeiraRespostaCumprida, isFalse);
      expect(i.sla.resolucaoMeta, isNull);
    });

    test('tolera snake_case e campos vazios', () {
      final i = AtendimentoInfo.fromJson({
        'protocol_number': '',
        'sentiment_score': '0.5',
      });
      expect(i.protocolo, isNull);
      expect(i.sentimentoScore, 0.5);
    });
  });
}
