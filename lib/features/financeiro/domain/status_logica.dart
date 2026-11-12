// Regras de status do lancamento (espelha transicaoStatus/comprovantePendente
// de lib/financeiro/validacao.ts e statusAlcancaveis da web).

/// Status alcancaveis a partir do atual.
List<String> statusAlcancaveis(String tipo, String status) {
  if (tipo == 'estorno') return status == 'cancelado' ? [] : ['cancelado'];
  final realizado = tipo == 'receita' ? 'recebido' : 'pago';
  if (status == 'cancelado') return ['previsto'];
  if (status == 'previsto') return [realizado, 'cancelado'];
  return ['previsto', 'cancelado'];
}

String statusRealizado(String tipo) => tipo == 'receita' ? 'recebido' : 'pago';

/// Despesa em rubrica que exige comprovante so vai para "pago" com documento.
bool comprovantePendente({
  required String tipo,
  required String statusAlvo,
  required bool exigeComprovante,
  required int qtdDocumentos,
}) =>
    tipo == 'despesa' &&
    statusAlvo == 'pago' &&
    exigeComprovante &&
    qtdDocumentos <= 0;

/// Mes fechado: prestacao com status diferente de "aberta" bloqueia escrita.
bool mesFechado(String? statusPrestacao) =>
    statusPrestacao != null && statusPrestacao != 'aberta';
