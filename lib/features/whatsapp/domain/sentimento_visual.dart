// Sentimento do contato — espelho de chat/SentimentIndicator.tsx (web).
// Valores da API: positive | neutral | negative | very_negative.
// Valor desconhecido cai em "neutral" (igual a web).

class SentimentoVisual {
  final String label;
  final String emoji;
  final int corArgb;
  const SentimentoVisual(this.label, this.emoji, this.corArgb);
}

const _sentimentos = {
  'positive': SentimentoVisual('Positivo', '😊', 0xFF22C55E),
  'neutral': SentimentoVisual('Neutro', '😐', 0xFFEAB308),
  'negative': SentimentoVisual('Negativo', '😟', 0xFFF97316),
  'very_negative': SentimentoVisual('Muito negativo', '😡', 0xFFEF4444),
};

/// null quando nao ha sentimento (a web nao renderiza nada).
SentimentoVisual? sentimentoVisual(String? sentimento) {
  if (sentimento == null || sentimento.isEmpty) return null;
  return _sentimentos[sentimento] ?? _sentimentos['neutral'];
}

String setaTrajetoria(String? trajetoria) {
  if (trajetoria == 'improving') return '↗';
  if (trajetoria == 'worsening') return '↘';
  return '→';
}

/// "+0.72" / "-0.45" / "N/A".
String formatarScoreSentimento(double? score) {
  if (score == null || score.isNaN) return 'N/A';
  return '${score >= 0 ? '+' : ''}${score.toStringAsFixed(2)}';
}
