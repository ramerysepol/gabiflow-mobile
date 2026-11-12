// Filtros da Mesa de destinações (espelha FiltrosDestinacoes da web) e a
// montagem dos parâmetros de consulta de GET /destinacoes.

class FiltrosDestinacao {
  final List<String> status;
  final List<String> area;
  final String? esfera;
  final int? ano;
  final int? emendaId;
  final String? municipioIbge;
  final String? bairro;
  final String? origem;

  /// 'me' | 'nenhum' | id do usuário.
  final String? responsavel;
  final bool somentePublicas;
  final String busca;
  final String ordem;
  final int pagina;
  final int limite;

  const FiltrosDestinacao({
    this.status = const [],
    this.area = const [],
    this.esfera,
    this.ano,
    this.emendaId,
    this.municipioIbge,
    this.bairro,
    this.origem,
    this.responsavel,
    this.somentePublicas = false,
    this.busca = '',
    this.ordem = '-updatedAt',
    this.pagina = 1,
    this.limite = 25,
  });

  /// Filtros iniciais a partir de links do Painel (?status=&area=&ano=...).
  factory FiltrosDestinacao.deQuery(Map<String, String> q) {
    List<String> lista(String? v) => (v ?? '')
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    String? t(String k) => (q[k] ?? '').trim().isEmpty ? null : q[k]!.trim();
    return FiltrosDestinacao(
      status: lista(q['status']),
      area: lista(q['area']),
      esfera: t('esfera'),
      ano: int.tryParse(q['ano'] ?? ''),
      emendaId: int.tryParse(q['emendaId'] ?? ''),
      municipioIbge: t('municipioIbge'),
      bairro: t('bairro'),
      origem: t('origem'),
      responsavel: t('responsavel'),
      somentePublicas: q['publica'] == '1',
      busca: q['q'] ?? '',
    );
  }

  /// Quantidade de filtros do painel (não conta busca nem ordem).
  int get ativos =>
      (status.isNotEmpty ? 1 : 0) +
      (area.isNotEmpty ? 1 : 0) +
      (esfera != null ? 1 : 0) +
      (ano != null ? 1 : 0) +
      (emendaId != null ? 1 : 0) +
      (municipioIbge != null ? 1 : 0) +
      (bairro != null ? 1 : 0) +
      (origem != null ? 1 : 0) +
      (responsavel != null ? 1 : 0) +
      (somentePublicas ? 1 : 0);

  FiltrosDestinacao copyWith({
    List<String>? status,
    List<String>? area,
    Object? esfera = _n,
    Object? ano = _n,
    Object? emendaId = _n,
    Object? municipioIbge = _n,
    Object? bairro = _n,
    Object? origem = _n,
    Object? responsavel = _n,
    bool? somentePublicas,
    String? busca,
    String? ordem,
    int? pagina,
    int? limite,
  }) => FiltrosDestinacao(
    status: status ?? this.status,
    area: area ?? this.area,
    esfera: identical(esfera, _n) ? this.esfera : esfera as String?,
    ano: identical(ano, _n) ? this.ano : ano as int?,
    emendaId: identical(emendaId, _n) ? this.emendaId : emendaId as int?,
    municipioIbge: identical(municipioIbge, _n)
        ? this.municipioIbge
        : municipioIbge as String?,
    bairro: identical(bairro, _n) ? this.bairro : bairro as String?,
    origem: identical(origem, _n) ? this.origem : origem as String?,
    responsavel: identical(responsavel, _n)
        ? this.responsavel
        : responsavel as String?,
    somentePublicas: somentePublicas ?? this.somentePublicas,
    busca: busca ?? this.busca,
    ordem: ordem ?? this.ordem,
    pagina: pagina ?? this.pagina,
    limite: limite ?? this.limite,
  );

  /// Limpa os filtros do painel e a busca; mantém ordem e limite.
  FiltrosDestinacao limpos() => FiltrosDestinacao(ordem: ordem, limite: limite);

  /// Alterna um status (contador clicável).
  FiltrosDestinacao alternarStatus(String s) {
    final novo = status.contains(s)
        ? status.where((x) => x != s).toList()
        : [...status, s];
    return copyWith(status: novo, pagina: 1);
  }

  /// Parâmetros de GET /destinacoes. Listas vão separadas por vírgula.
  Map<String, dynamic> toQuery() {
    final q = <String, dynamic>{
      'page': pagina,
      'limit': limite,
      'ordem': ordem,
    };
    if (status.isNotEmpty) q['status'] = status.join(',');
    if (area.isNotEmpty) q['area'] = area.join(',');
    if (esfera != null) q['esfera'] = esfera;
    if (ano != null) q['ano'] = ano;
    if (emendaId != null) q['emendaId'] = emendaId;
    if (municipioIbge != null) q['municipioIbge'] = municipioIbge;
    if (bairro != null && bairro!.trim().isNotEmpty) q['bairro'] = bairro;
    if (origem != null) q['origem'] = origem;
    if (responsavel != null) q['responsavel'] = responsavel;
    if (somentePublicas) q['publica'] = '1';
    if (busca.trim().isNotEmpty) q['q'] = busca.trim();
    return q;
  }
}

const _n = Object();
