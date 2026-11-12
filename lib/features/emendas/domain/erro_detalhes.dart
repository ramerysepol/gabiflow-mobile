// Erro da API de Emendas com `details` (SALDO_INSUFICIENTE, recusa de arquivo)
// e o texto do diálogo "Registrar mesmo assim?". Lógica pura.

import '../../../core/formatacao/moeda.dart';
import '../../demands/data/datasources/erro_api.dart';
import '../../financeiro/domain/recusa_arquivo.dart';

/// [ErroApi] que preserva `details`; a mensagem já sai específica para
/// recusa de arquivo.
class ErroApiDetalhes extends ErroApi {
  final Map<String, dynamic> details;
  const ErroApiDetalhes(
    super.mensagem, {
    super.status,
    super.codigo,
    this.details = const {},
  });

  /// Monta do corpo {error, code, details} da resposta.
  factory ErroApiDetalhes.deCorpo(Map<String, dynamic> corpo, int status) {
    final codigo = corpo['code']?.toString();
    final d = corpo['details'];
    final details = d is Map
        ? Map<String, dynamic>.from(d)
        : <String, dynamic>{};
    return ErroApiDetalhes(
      mensagemRecusaArquivo(codigo, details, status: status) ??
          corpo['error']?.toString() ??
          'Erro desconhecido',
      status: status,
      codigo: codigo,
      details: details,
    );
  }
}

/// Texto do diálogo de saldo: saldo disponível e quanto excede. Cai na
/// mensagem do servidor quando faltam os números.
String textoSaldoInsuficiente(ErroApi e) {
  final d = e is ErroApiDetalhes ? e.details : const <String, dynamic>{};
  if (!d.containsKey('saldo') || !d.containsKey('excedente')) return e.mensagem;
  final saldo = numeroDe(d['saldo']);
  final excedente = numeroDe(d['excedente']);
  return 'Saldo disponível: ${formatarMoeda(saldo)}.\n'
      'O valor informado excede o saldo em ${formatarMoeda(excedente)}.';
}
