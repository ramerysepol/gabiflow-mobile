// Logica pura do Orcamento anual (espelha TabelaOrcamento.tsx).
import '../data/models/orcamento_models.dart';
import 'semaforo.dart';

/// Percentual realizado sobre o planejado (0 sem planejado).
double percentualOrcamento(double realizado, double planejado) =>
    planejado > 0 ? realizado / planejado * 100 : 0;

/// Mesma regra da web: > 100 estouro, >= 80 atencao, senao ok.
String nivelOrcamento(double percentual) => nivelAlerta(percentual);

/// Valor digitado ("1.234,56", "1234.5", "R$ 10") -> numero; vazio -> 0.
double lerValorDigitado(String texto) {
  var t = texto.replaceAll(RegExp(r'[^\d.,-]'), '');
  if (t.isEmpty) return 0;
  if (t.contains(',')) {
    t = t.replaceAll('.', '').replaceAll(',', '.');
  } else if (RegExp(r'^\d{1,3}(\.\d{3})+$').hasMatch(t)) {
    t = t.replaceAll('.', ''); // "1.234" = mil duzentos e trinta e quatro
  }
  final v = double.tryParse(t) ?? 0;
  return (v * 100).round() / 100;
}

/// Totais com as edicoes pendentes aplicadas sobre o planejado.
({double planejado, double realizado}) totaisOrcamento(
  List<LinhaOrcamento> linhas,
  Map<int, double> edicao,
) {
  var plan = 0.0;
  var real = 0.0;
  for (final l in linhas) {
    plan += edicao[l.rubricaId] ?? l.planejado;
    real += l.realizado;
  }
  return (planejado: plan, realizado: real);
}

/// Agrupa por verba preservando a ordem de chegada.
Map<String, List<LinhaOrcamento>> agruparPorVerba(List<LinhaOrcamento> linhas) {
  final m = <String, List<LinhaOrcamento>>{};
  for (final l in linhas) {
    m.putIfAbsent(l.verbaNome, () => []).add(l);
  }
  return m;
}

/// Anos oferecidos (a web mostra de ano+1 a ano-2).
List<int> anosOrcamento(int anoAtual) => [
  anoAtual + 1,
  anoAtual,
  anoAtual - 1,
  anoAtual - 2,
];

/// Apenas o que mudou de fato em relacao ao servidor (remove edicoes iguais).
Map<int, double> edicoesReais(
  List<LinhaOrcamento> linhas,
  Map<int, double> edicao,
) {
  final r = <int, double>{};
  for (final l in linhas) {
    final e = edicao[l.rubricaId];
    if (e != null && (e - l.planejado).abs() >= 0.005) r[l.rubricaId] = e;
  }
  return r;
}

/// Payload completo (a API recebe todas as linhas, como a web).
Map<int, double> payloadOrcamento(
  List<LinhaOrcamento> linhas,
  Map<int, double> edicao,
) => {for (final l in linhas) l.rubricaId: edicao[l.rubricaId] ?? l.planejado};
