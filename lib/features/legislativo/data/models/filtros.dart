// Filtros das listas (query da API: relacao, situacao_grupo, ano, tipo, q,
// monitorado_id / lido, tipo).

class ProposicaoFiltros {
  const ProposicaoFiltros({
    this.q = '',
    this.relacao,
    this.situacaoGrupo,
    this.ano,
    this.tipo,
    this.monitoradoId,
  });

  final String q;
  final String? relacao;
  final String? situacaoGrupo;
  final int? ano;
  final String? tipo;
  final int? monitoradoId;

  /// Quantos filtros (alem da busca) estao ligados.
  int get ativos => [
    relacao,
    situacaoGrupo,
    ano,
    tipo,
    monitoradoId,
  ].where((e) => e != null).length;

  bool get vazio => ativos == 0 && q.trim().isEmpty;

  ProposicaoFiltros copyWith({
    String? q,
    String? Function()? relacao,
    String? Function()? situacaoGrupo,
    int? Function()? ano,
    String? Function()? tipo,
    int? Function()? monitoradoId,
  }) => ProposicaoFiltros(
    q: q ?? this.q,
    relacao: relacao != null ? relacao() : this.relacao,
    situacaoGrupo: situacaoGrupo != null ? situacaoGrupo() : this.situacaoGrupo,
    ano: ano != null ? ano() : this.ano,
    tipo: tipo != null ? tipo() : this.tipo,
    monitoradoId: monitoradoId != null ? monitoradoId() : this.monitoradoId,
  );

  Map<String, dynamic> toQuery({int pagina = 1, int limite = 20}) => {
    if (q.trim().isNotEmpty) 'q': q.trim(),
    'relacao': ?relacao,
    'situacao_grupo': ?situacaoGrupo,
    'ano': ?ano,
    if (tipo != null && tipo!.trim().isNotEmpty) 'tipo': tipo!.trim(),
    'monitorado_id': ?monitoradoId,
    'pagina': pagina,
    'limite': limite,
  };

  /// Le a query da rota (`?situacao_grupo=tramitando&ano=2026`).
  factory ProposicaoFiltros.daQuery(Map<String, String> q) => ProposicaoFiltros(
    relacao: q['relacao'],
    situacaoGrupo: q['situacao_grupo'],
    ano: int.tryParse(q['ano'] ?? ''),
    tipo: q['tipo'],
    monitoradoId: int.tryParse(q['monitorado_id'] ?? ''),
  );

  @override
  bool operator ==(Object other) =>
      other is ProposicaoFiltros &&
      other.q == q &&
      other.relacao == relacao &&
      other.situacaoGrupo == situacaoGrupo &&
      other.ano == ano &&
      other.tipo == tipo &&
      other.monitoradoId == monitoradoId;

  @override
  int get hashCode =>
      Object.hash(q, relacao, situacaoGrupo, ano, tipo, monitoradoId);
}

/// Filtro de leitura dos alertas.
enum FiltroLido { todos, naoLidos, lidos }

class AlertaFiltros {
  const AlertaFiltros({this.lido = FiltroLido.todos, this.tipo});
  final FiltroLido lido;
  final String? tipo;

  Map<String, dynamic> toQuery({int pagina = 1, int limite = 30}) => {
    if (lido != FiltroLido.todos) 'lido': lido == FiltroLido.lidos ? 1 : 0,
    if (tipo != null && tipo!.isNotEmpty) 'tipo': tipo,
    'pagina': pagina,
    'limite': limite,
  };

  factory AlertaFiltros.daQuery(Map<String, String> q) {
    final l = q['lido'];
    return AlertaFiltros(
      lido: (l == '0' || l == 'false')
          ? FiltroLido.naoLidos
          : (l == '1' || l == 'true')
          ? FiltroLido.lidos
          : FiltroLido.todos,
      tipo: q['tipo'],
    );
  }
}
