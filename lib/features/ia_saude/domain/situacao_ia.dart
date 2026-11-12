/// Situação de uma chave de IA, igual ao `SituacaoSaude` do servidor.
enum SituacaoIa {
  naoConfigurada('nao_configurada', 0),
  ok('ok', 1),
  desconhecido('desconhecido', 2),
  creditosBaixos('creditos_baixos', 3),
  indisponivel('indisponivel', 4),
  modeloIndisponivel('modelo_indisponivel', 5),
  chaveInvalida('chave_invalida', 6),
  semCreditos('sem_creditos', 7);

  const SituacaoIa(this.codigo, this.gravidade);

  /// Texto enviado pelo servidor.
  final String codigo;

  /// Quanto maior, mais grave (mesma ordem do contrato).
  final int gravidade;

  /// Texto desconhecido ou ausente vira [desconhecido] (nunca quebra).
  static SituacaoIa deTexto(Object? valor) {
    if (valor is! String) return SituacaoIa.desconhecido;
    for (final s in SituacaoIa.values) {
      if (s.codigo == valor) return s;
    }
    return SituacaoIa.desconhecido;
  }

  /// Merece alerta (faixa/indicador): problemas reais, não "ok" nem "não configurada".
  bool get eProblema => gravidade >= creditosBaixos.gravidade;

  /// Vermelho no app: sem créditos ou chave recusada.
  bool get eCritica => this == semCreditos || this == chaveInvalida;
}
