import '../../../core/formatacao/competencia.dart';
import 'filtros_lancamentos.dart';
import 'vocabulario.dart';

/// Filtros iniciais da lista a partir da query da rota
/// (`?competencia=2026-11&verba=1&rubrica=3&status=previsto,pago&tipo=despesa...`).
/// Sem nenhum parametro, abre o mes corrente.
FiltrosLancamentos filtrosDaQuery(Map<String, String> q) {
  final comp = competenciaValida(q['competencia']) ? q['competencia'] : null;
  final de = competenciaValida(q['de']) ? q['de'] : null;
  final ate = competenciaValida(q['ate']) ? q['ate'] : null;
  final status = (q['status'] ?? '')
      .split(',')
      .where(statusLancamento.contains)
      .toSet();
  final tipo = labelTipoLancamento.containsKey(q['tipo']) ? q['tipo'] : null;
  final origem = labelOrigem.containsKey(q['origem']) ? q['origem'] : null;
  final porPeriodo = de != null || ate != null;
  return FiltrosLancamentos(
    competencia: porPeriodo ? null : (comp ?? competenciaDe()),
    de: de,
    ate: ate,
    verba: int.tryParse(q['verba'] ?? ''),
    rubrica: int.tryParse(q['rubrica'] ?? ''),
    status: status,
    tipo: tipo,
    fornecedor: int.tryParse(q['fornecedor'] ?? ''),
    conta: int.tryParse(q['conta'] ?? ''),
    origem: origem,
    semComprovante: q['semComprovante'] == '1',
    q: q['q'] ?? '',
  );
}
