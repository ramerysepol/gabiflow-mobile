// Filtros da lista de emendas (envelopes): espelha FiltrosEmendas da web.

class FiltrosEmenda {
  final int? ano;
  final String? esfera;
  final String? tipo;
  final String? status;
  final String busca;
  final int pagina;
  final int limite;

  const FiltrosEmenda({
    this.ano,
    this.esfera,
    this.tipo,
    this.status,
    this.busca = '',
    this.pagina = 1,
    this.limite = 24,
  });

  FiltrosEmenda copyWith({
    Object? ano = _n,
    Object? esfera = _n,
    Object? tipo = _n,
    Object? status = _n,
    String? busca,
    int? pagina,
  }) => FiltrosEmenda(
    ano: identical(ano, _n) ? this.ano : ano as int?,
    esfera: identical(esfera, _n) ? this.esfera : esfera as String?,
    tipo: identical(tipo, _n) ? this.tipo : tipo as String?,
    status: identical(status, _n) ? this.status : status as String?,
    busca: busca ?? this.busca,
    // Qualquer mudança de filtro volta à primeira página.
    pagina: pagina ?? 1,
    limite: limite,
  );

  FiltrosEmenda comPagina(int p) => FiltrosEmenda(
    ano: ano,
    esfera: esfera,
    tipo: tipo,
    status: status,
    busca: busca,
    pagina: p,
    limite: limite,
  );

  bool get temFiltro =>
      ano != null ||
      esfera != null ||
      tipo != null ||
      status != null ||
      busca.trim().isNotEmpty;

  Map<String, dynamic> toQuery() => {
    if (ano != null) 'ano': ano,
    if (esfera != null) 'esfera': esfera,
    if (tipo != null) 'tipo': tipo,
    if (status != null) 'status': status,
    if (busca.trim().isNotEmpty) 'q': busca.trim(),
    'page': pagina,
    'limit': limite,
  };

  @override
  bool operator ==(Object other) =>
      other is FiltrosEmenda &&
      other.ano == ano &&
      other.esfera == esfera &&
      other.tipo == tipo &&
      other.status == status &&
      other.busca.trim() == busca.trim() &&
      other.pagina == pagina &&
      other.limite == limite;

  @override
  int get hashCode =>
      Object.hash(ano, esfera, tipo, status, busca.trim(), pagina, limite);
}

const _n = Object();

/// Total de páginas (mínimo 1).
int totalPaginas(int total, int limite) =>
    limite <= 0 ? 1 : ((total + limite - 1) ~/ limite).clamp(1, 1 << 30);
