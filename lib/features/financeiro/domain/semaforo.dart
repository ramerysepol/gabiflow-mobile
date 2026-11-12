// Semaforo de rubrica/verba (espelha lib/financeiro/saldo.ts da web):
// > 100% estouro; >= percentual de alerta (padrao 80) atencao; senao ok.

const percentualAlertaPadrao = 80;

String nivelAlerta(
  double percentual, {
  int alertaPercentual = percentualAlertaPadrao,
  bool temLimite = true,
}) {
  if (!temLimite) return 'ok';
  if (percentual > 100) return 'estouro';
  if (percentual >= alertaPercentual) return 'atencao';
  return 'ok';
}

/// Fracao 0..1 de [parte] sobre [base] para as barras (limitada a 0..1).
double fracaoBarra(double parte, double base) {
  if (base <= 0) return 0;
  return (parte / base).clamp(0.0, 1.0);
}

/// Base da barra: o maior entre o valor/teto e o comprometido, para que o
/// estouro nao saia da barra.
double baseDaBarra(double? valor, double gasto, double previsto) {
  final comprometido = gasto + previsto;
  final v = valor ?? 0;
  return v > comprometido ? v : comprometido;
}
