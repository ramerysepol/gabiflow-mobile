// Parecer do Motor de Constitucionalidade (POST /api/ai/ideias/analisar e
// campo `analise` de GET /api/ai/ideias/:id).

class VerificacaoMotor {
  final bool ok;
  final String justificativa;
  final String? baseLegal;
  const VerificacaoMotor(this.ok, this.justificativa, this.baseLegal);

  factory VerificacaoMotor.fromJson(
    Object? j, {
    String chaveTexto = 'justificativa',
  }) {
    final m = j is Map ? j : const <String, dynamic>{};
    return VerificacaoMotor(
      m['ok'] == true,
      (m[chaveTexto] ?? m['justificativa'] ?? m['descricao'] ?? '').toString(),
      m['base_legal']?.toString(),
    );
  }
}

class AnaliseMotor {
  final String selo; // verde | amarelo | vermelho
  final String justificativaSelo;
  final String recomendacao;
  final String mensagemAssessor;
  final String tipoRecomendado;
  final bool convertido;
  final String? motivoConversao;
  final VerificacaoMotor competencia;
  final VerificacaoMotor iniciativa;
  final VerificacaoMotor despesa;
  final bool despesaRequerFonte;
  final VerificacaoMotor quorum;
  final String quorumDescricao;
  final List<String> referencias;

  const AnaliseMotor({
    required this.selo,
    required this.justificativaSelo,
    required this.recomendacao,
    required this.mensagemAssessor,
    required this.tipoRecomendado,
    required this.convertido,
    required this.competencia,
    required this.iniciativa,
    required this.despesa,
    required this.despesaRequerFonte,
    required this.quorum,
    required this.quorumDescricao,
    required this.referencias,
    this.motivoConversao,
  });

  factory AnaliseMotor.fromJson(Map<String, dynamic> j) {
    final quorum = j['quorum'] is Map
        ? j['quorum'] as Map
        : const <String, dynamic>{};
    final despesa = j['despesa'] is Map
        ? j['despesa'] as Map
        : const <String, dynamic>{};
    return AnaliseMotor(
      selo: (j['selo'] ?? 'amarelo').toString(),
      justificativaSelo: (j['justificativa_selo'] ?? '').toString(),
      recomendacao: (j['recomendacao'] ?? '').toString(),
      mensagemAssessor: (j['mensagem_assessor'] ?? '').toString(),
      tipoRecomendado: (j['tipo_recomendado'] ?? '').toString(),
      convertido: j['convertido'] == true,
      motivoConversao: j['motivo_conversao']?.toString(),
      competencia: VerificacaoMotor.fromJson(j['competencia']),
      iniciativa: VerificacaoMotor.fromJson(j['iniciativa']),
      despesa: VerificacaoMotor.fromJson(despesa),
      despesaRequerFonte: despesa['requer_fonte'] == true,
      quorum: VerificacaoMotor.fromJson(quorum, chaveTexto: 'descricao'),
      quorumDescricao: (quorum['descricao'] ?? '').toString(),
      referencias: (j['referencias'] is List)
          ? (j['referencias'] as List).map((e) => e.toString()).toList()
          : const [],
    );
  }
}
