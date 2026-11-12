// Apresentação do envelope: segmentos da barra de execução e alertas de saldo.

import '../data/models/envelope_modelos.dart';
import 'formatacao_emendas.dart';

/// Barra do envelope: destinado + empenhado + liquidado + pago (a web mostra
/// o "Destinado" só no envelope, não na destinação).
List<SegmentoExecucao> segmentosEnvelope(TotaisEmenda t) => [
  SegmentoExecucao('destinado', 'Destinado', t.destinado, 0xFF0EA5E9),
  ...segmentosExecucao(
    empenhado: t.empenhado,
    liquidado: t.liquidado,
    pago: t.pago,
  ),
];

/// Saldo negativo = destinado acima do valor da emenda (aparece em vermelho).
bool saldoNegativo(TotaisEmenda t) => t.saldo < 0;

/// Cabeçalho da lista: "3 envelopes" / "1 envelope".
String contagemEnvelopes(int total) =>
    '$total envelope${total == 1 ? '' : 's'}';

/// "2026 · nº 2024100 · 3 destinações".
String subtituloEmenda(EmendaResumo e) {
  final n = e.qtdDestinacoes;
  return '${e.ano}${e.numeroOficial != null ? ' · nº ${e.numeroOficial}' : ''}'
      ' · $n destinaç${n == 1 ? 'ão' : 'ões'}';
}
