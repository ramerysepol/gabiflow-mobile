import '../../../../core/formatacao/moeda.dart';
import 'json_util.dart';
import 'lancamento_models.dart';

/// Rubrica como vem dentro do saldo do mes.
class RubricaInfo {
  const RubricaInfo({
    required this.id,
    required this.verbaId,
    required this.nome,
    required this.tipo,
    this.exigeComprovante = false,
    this.exigeFornecedor = false,
  });

  final int id;
  final int verbaId;
  final String nome;
  final String tipo; // despesa | receita
  final bool exigeComprovante;
  final bool exigeFornecedor;

  factory RubricaInfo.fromJson(Map<String, dynamic> j) => RubricaInfo(
    id: inteiroOuNulo(j['id']) ?? 0,
    verbaId: inteiroOuNulo(j['verbaId']) ?? 0,
    nome: textoOuNulo(j['nome']) ?? '',
    tipo: textoOuNulo(j['tipo']) ?? 'despesa',
    exigeComprovante: j['exigeComprovante'] == true,
    exigeFornecedor: j['exigeFornecedor'] == true,
  );
}

class SaldoRubrica {
  const SaldoRubrica({
    required this.rubrica,
    required this.gasto,
    required this.previsto,
    required this.percentual,
    required this.alerta,
    this.teto,
    this.saldo,
  });

  final RubricaInfo rubrica;
  final double? teto;
  final double gasto;
  final double previsto;
  final double? saldo;
  final double percentual;
  final String alerta; // ok | atencao | estouro

  factory SaldoRubrica.fromJson(Map<String, dynamic> j) => SaldoRubrica(
    rubrica: RubricaInfo.fromJson(mapa(j['rubrica'])),
    teto: numeroOuNulo(j['teto']),
    gasto: numeroDe(j['gasto']),
    previsto: numeroDe(j['previsto']),
    saldo: numeroOuNulo(j['saldo']),
    percentual: numeroDe(j['percentual']),
    alerta: textoOuNulo(j['alerta']) ?? 'ok',
  );
}

class SaldoVerba {
  const SaldoVerba({
    required this.id,
    required this.nome,
    required this.tipo,
    required this.periodicidade,
    required this.competencia,
    required this.valor,
    required this.gasto,
    required this.previsto,
    required this.saldo,
    required this.percentual,
    required this.rubricas,
    this.statusPrestacao,
  });

  final int id;
  final String nome;
  final String tipo;
  final String periodicidade;
  final String competencia;

  /// Valor mensal da verba.
  final double valor;
  final double gasto;
  final double previsto;
  final double saldo;
  final double percentual;
  final List<SaldoRubrica> rubricas;
  final String? statusPrestacao;

  bool get fechada => statusPrestacao != null && statusPrestacao != 'aberta';

  factory SaldoVerba.fromJson(Map<String, dynamic> j) {
    final v = mapa(j['verba']);
    final p = j['prestacao'] is Map ? mapa(j['prestacao']) : null;
    return SaldoVerba(
      id: inteiroOuNulo(v['id']) ?? 0,
      nome: textoOuNulo(v['nome']) ?? '',
      tipo: textoOuNulo(v['tipo']) ?? 'outra',
      periodicidade: textoOuNulo(v['periodicidade']) ?? 'mensal',
      competencia: textoOuNulo(j['competencia']) ?? '',
      valor: numeroDe(j['valor']),
      gasto: numeroDe(j['gasto']),
      previsto: numeroDe(j['previsto']),
      saldo: numeroDe(j['saldo']),
      percentual: numeroDe(j['percentual']),
      rubricas: [
        for (final r in listaMapas(j['rubricas'])) SaldoRubrica.fromJson(r),
      ],
      statusPrestacao: p == null ? null : textoOuNulo(p['status']),
    );
  }
}

class SaldoResposta {
  const SaldoResposta({
    required this.competencia,
    required this.verbas,
    required this.alertas,
    required this.vencimentos,
  });

  final String competencia;
  final List<SaldoVerba> verbas;
  final List<SaldoRubrica> alertas;
  final List<LancamentoResumo> vencimentos;

  factory SaldoResposta.fromJson(Map<String, dynamic> j) => SaldoResposta(
    competencia: textoOuNulo(j['competencia']) ?? '',
    verbas: [for (final v in listaMapas(j['verbas'])) SaldoVerba.fromJson(v)],
    alertas: [
      for (final a in listaMapas(j['alertas'])) SaldoRubrica.fromJson(a),
    ],
    vencimentos: [
      for (final l in listaMapas(j['proximosVencimentos']))
        LancamentoResumo.fromJson(l),
    ],
  );
}

class EvolucaoMes {
  const EvolucaoMes({
    required this.mes,
    required this.gasto,
    required this.previsto,
    required this.receitas,
  });

  final String mes; // YYYY-MM-DD ou YYYY-MM
  final double gasto;
  final double previsto;
  final double receitas;

  String get competencia => mes.length >= 7 ? mes.substring(0, 7) : mes;

  factory EvolucaoMes.fromJson(Map<String, dynamic> j) => EvolucaoMes(
    mes: textoOuNulo(j['mes']) ?? '',
    gasto: numeroDe(j['gasto']),
    previsto: numeroDe(j['previsto']),
    receitas: numeroDe(j['receitas']),
  );
}
