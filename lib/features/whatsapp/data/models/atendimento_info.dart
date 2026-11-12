/// Protocolo, sentimento e SLA de uma conversa. Vem no proprio payload da
/// conversa (lista e detalhe) em camelCase, como a web le (ChatHeader.tsx /
/// ConversationList.tsx); aceita snake_case por tolerancia.
library;

import '../../domain/sla_atendimento.dart';

DateTime? _dt(dynamic v) => v == null ? null : DateTime.tryParse(v.toString());

double? _num(dynamic v) =>
    v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '');

bool? _bool(dynamic v) => v is bool ? v : null;

class AtendimentoInfo {
  final String? protocolo;
  final String? sentimento;
  final double? sentimentoScore;
  final String? sentimentoTrajetoria;
  final SlaMetas sla;

  const AtendimentoInfo({
    this.protocolo,
    this.sentimento,
    this.sentimentoScore,
    this.sentimentoTrajetoria,
    this.sla = const SlaMetas(),
  });

  static const vazio = AtendimentoInfo();

  factory AtendimentoInfo.fromJson(Map<String, dynamic> j) {
    String? txt(String a, String b) {
      final v = (j[a] ?? j[b])?.toString();
      return (v == null || v.isEmpty) ? null : v;
    }

    return AtendimentoInfo(
      protocolo: txt('protocolNumber', 'protocol_number'),
      sentimento: txt('currentSentiment', 'current_sentiment'),
      sentimentoScore: _num(j['sentimentScore'] ?? j['sentiment_score']),
      sentimentoTrajetoria: txt('sentimentTrajectory', 'sentiment_trajectory'),
      sla: SlaMetas(
        primeiraRespostaMeta: _dt(
          j['slaFirstResponseTarget'] ?? j['sla_first_response_target'],
        ),
        primeiraRespostaCumprida: _bool(
          j['slaFirstResponseMet'] ?? j['sla_first_response_met'],
        ),
        resolucaoMeta: _dt(
          j['slaResolutionTarget'] ?? j['sla_resolution_target'],
        ),
        resolucaoCumprida: _bool(
          j['slaResolutionMet'] ?? j['sla_resolution_met'],
        ),
      ),
    );
  }
}
