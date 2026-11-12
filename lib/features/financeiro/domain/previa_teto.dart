import '../../../core/formatacao/moeda.dart';
import '../data/models/saldo_models.dart';

/// Excesso sobre o teto (da previa local ou do 409 TETO_EXCEDIDO).
class DadosTeto {
  const DadosTeto({
    required this.nivel,
    required this.nome,
    required this.limite,
    required this.acumulado,
    required this.excedente,
  });

  final String nivel; // rubrica | verba
  final String nome;
  final double limite;
  final double acumulado;
  final double excedente;

  factory DadosTeto.fromDetails(Map<String, dynamic> d) => DadosTeto(
    nivel: d['nivel']?.toString() ?? 'rubrica',
    nome: d['nome']?.toString() ?? '',
    limite: numeroDe(d['limite']),
    acumulado: numeroDe(d['acumulado']),
    excedente: numeroDe(d['excedente']),
  );

  /// Mesma frase da web.
  String get texto {
    final alvo = nivel == 'rubrica'
        ? 'o teto da rubrica "$nome"'
        : 'o valor mensal da verba "$nome"';
    return 'Excede $alvo em ${formatarMoeda(excedente)} '
        '(limite ${formatarMoeda(limite)}, já comprometido ${formatarMoeda(acumulado)}).';
  }
}

double _arred(double v) => (v * 100).round() / 100;

/// Previa do teto com os saldos ja carregados (espelha `preverTeto` da web).
/// [valorAtual] e' o valor do proprio lancamento na mesma competencia (edicao),
/// que sai do acumulado. Devolve null quando cabe no teto.
DadosTeto? preverTeto({
  required String tipo,
  required double? valor,
  SaldoRubrica? saldoRubrica,
  SaldoVerba? saldoVerba,
  double valorAtual = 0,
}) {
  if (tipo != 'despesa' ||
      valor == null ||
      valor <= 0 ||
      saldoRubrica == null) {
    return null;
  }
  final acumR = _max0(saldoRubrica.gasto + saldoRubrica.previsto - valorAtual);
  final teto = saldoRubrica.teto;
  if (teto != null && teto > 0 && acumR + valor > teto + 0.005) {
    return DadosTeto(
      nivel: 'rubrica',
      nome: saldoRubrica.rubrica.nome,
      limite: teto,
      acumulado: acumR,
      excedente: _arred(acumR + valor - teto),
    );
  }
  if (saldoVerba != null && saldoVerba.valor > 0) {
    final acumV = _max0(saldoVerba.gasto + saldoVerba.previsto - valorAtual);
    if (acumV + valor > saldoVerba.valor + 0.005) {
      return DadosTeto(
        nivel: 'verba',
        nome: saldoVerba.nome,
        limite: saldoVerba.valor,
        acumulado: acumV,
        excedente: _arred(acumV + valor - saldoVerba.valor),
      );
    }
  }
  return null;
}

double _max0(double v) => v < 0 ? 0 : v;
