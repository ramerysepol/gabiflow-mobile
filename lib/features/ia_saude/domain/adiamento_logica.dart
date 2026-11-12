import 'alerta_ia.dart';
import 'situacao_ia.dart';

/// "Lembrar depois" da faixa de alerta. Vale para o conjunto de alertas do
/// momento em que foi pedido; fica só em memória.
class AdiamentoIa {
  const AdiamentoIa({required this.ate, required this.situacoes});

  final DateTime ate;

  /// Situação de cada chave (`origem:provedor`) quando o adiamento foi pedido.
  final Map<String, SituacaoIa> situacoes;
}

/// Tempo de adiamento pela gravidade do pior alerta: 30 min para sem créditos
/// e chave recusada; 4 h para o resto.
Duration duracaoDoAdiamento(List<AlertaIa> alertas) {
  final grave = alertas.any((a) => a.situacao.eCritica);
  return grave ? const Duration(minutes: 30) : const Duration(hours: 4);
}

/// Cria o adiamento a partir dos alertas atuais.
AdiamentoIa criarAdiamento(List<AlertaIa> alertas, DateTime agora) =>
    AdiamentoIa(
      ate: agora.add(duracaoDoAdiamento(alertas)),
      situacoes: {for (final a in alertas) a.chave: a.situacao},
    );

/// A faixa deve ficar escondida agora? Não, se: não há adiamento, o prazo
/// acabou, surgiu um alerta novo ou algum alerta piorou.
bool faixaAdiada(
  AdiamentoIa? adiamento,
  List<AlertaIa> alertas,
  DateTime agora,
) {
  if (adiamento == null || alertas.isEmpty) return false;
  if (!agora.isBefore(adiamento.ate)) return false;
  for (final a in alertas) {
    final antes = adiamento.situacoes[a.chave];
    if (antes == null) return false;
    if (a.situacao.gravidade > antes.gravidade) return false;
  }
  return true;
}
