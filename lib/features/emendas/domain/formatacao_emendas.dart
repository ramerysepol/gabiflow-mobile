// Apresentação de valores de Emendas: percentual, prazo com semáforo, link do
// WhatsApp e tamanho de arquivo. Funções puras (testáveis).

/// Percentual inteiro (0–100) de [parte] sobre [total].
int percentual(double parte, double total) {
  if (total <= 0) return 0;
  return ((parte / total) * 100).round().clamp(0, 100);
}

enum SemaforoPrazo { concluido, vencido, alerta, ok }

class PrazoVisual {
  final SemaforoPrazo cor;
  final String texto;
  const PrazoVisual(this.cor, this.texto);
}

/// Semáforo e texto do prazo (igual a classePrazo/textoPrazo da web).
PrazoVisual prazoVisual({
  required bool concluido,
  required int diasRestantes,
  required int alertarDias,
}) {
  if (concluido) return const PrazoVisual(SemaforoPrazo.concluido, 'Concluído');
  if (diasRestantes < 0) {
    return PrazoVisual(
      SemaforoPrazo.vencido,
      'Venceu há ${diasRestantes.abs()} d',
    );
  }
  if (diasRestantes == 0) {
    return const PrazoVisual(SemaforoPrazo.alerta, 'Vence hoje');
  }
  final cor = diasRestantes <= alertarDias
      ? SemaforoPrazo.alerta
      : SemaforoPrazo.ok;
  return PrazoVisual(cor, '$diasRestantes dias');
}

/// https://wa.me/55DDDNUMERO, ou null se faltar telefone (menos de 10 dígitos).
String? linkWhatsApp(String? telefone) {
  final dig = (telefone ?? '').replaceAll(RegExp(r'\D'), '');
  if (dig.length < 10) return null;
  return 'https://wa.me/${dig.startsWith('55') ? dig : '55$dig'}';
}

String formatarTamanho(int? bytes) {
  if (bytes == null || bytes <= 0) return '';
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1).replaceAll('.', ',')} MB';
}

/// Texto "há 3 h", "ontem", "12/10/2026" para a linha do tempo.
String tempoRelativo(DateTime? d, {DateTime? agora}) {
  if (d == null) return '';
  final hoje = agora ?? DateTime.now();
  final dif = hoje.difference(d.toLocal());
  if (dif.inMinutes < 1) return 'agora';
  if (dif.inMinutes < 60) return 'há ${dif.inMinutes} min';
  if (dif.inHours < 24) return 'há ${dif.inHours} h';
  if (dif.inDays == 1) return 'ontem';
  if (dif.inDays < 7) return 'há ${dif.inDays} dias';
  final l = d.toLocal();
  String d2(int n) => n.toString().padLeft(2, '0');
  return '${d2(l.day)}/${d2(l.month)}/${l.year}';
}

/// Segmentos da barra de execução (valores de empenhado/liquidado/pago).
class SegmentoExecucao {
  final String chave;
  final String rotulo;
  final double valor;
  final int cor;
  const SegmentoExecucao(this.chave, this.rotulo, this.valor, this.cor);
}

List<SegmentoExecucao> segmentosExecucao({
  required double empenhado,
  required double liquidado,
  required double pago,
}) => [
  SegmentoExecucao('empenhado', 'Empenhado', empenhado, 0xFF8B5CF6),
  SegmentoExecucao('liquidado', 'Liquidado', liquidado, 0xFF3B82F6),
  SegmentoExecucao('pago', 'Pago', pago, 0xFFF59E0B),
];

/// URL da tela de lançamento financeiro vinculado à destinação.
String urlLancarDespesaVinculada(int destinacaoId) =>
    '/home/financeiro/lancamentos/novo?emendaDestinacaoId=$destinacaoId';
