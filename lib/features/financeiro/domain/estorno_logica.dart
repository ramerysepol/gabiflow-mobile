// Teto do estorno parcial. O servidor limita ao RESTANTE (valor menos o que
// já foi estornado); o app usava o valor total e deixava passar estornos
// repetidos até o 400. `valorRestante` vem no detalhe do lançamento (pode
// faltar em servidor antigo: então vale o valor total, e o 400 do servidor
// aparece como mensagem).

/// Teto do estorno: o restante informado pelo servidor ou, na falta dele, o
/// valor total do lançamento.
double tetoEstorno({required double valorTotal, double? valorRestante}) {
  if (valorRestante == null) return valorTotal;
  if (valorRestante < 0) return 0;
  return valorRestante > valorTotal ? valorTotal : valorRestante;
}

/// Mensagem de erro do valor digitado; nulo se válido.
String? validarValorEstorno(
  double? valor,
  double teto,
  String Function(double) formatar,
) {
  if (teto <= 0) return 'Este lançamento já foi estornado por inteiro.';
  if (valor == null || valor <= 0 || valor > teto + 0.005) {
    return 'O valor deve ficar entre R\$ 0,01 e ${formatar(teto)}.';
  }
  return null;
}

/// Valor enviado ao servidor: nulo (estorno integral do restante) quando o
/// valor digitado cobre todo o teto.
double? valorEnviadoEstorno(double valor, double teto) =>
    (valor - teto).abs() < 0.005 ? null : valor;
