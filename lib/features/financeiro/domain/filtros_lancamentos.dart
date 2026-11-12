import '../../../core/formatacao/competencia.dart';

const _sem = Object();

/// Filtros da lista de lancamentos (mesmos nomes de parametro da API).
class FiltrosLancamentos {
  const FiltrosLancamentos({
    this.competencia,
    this.de,
    this.ate,
    this.verba,
    this.rubrica,
    this.status = const {},
    this.tipo,
    this.fornecedor,
    this.conta,
    this.origem,
    this.semComprovante = false,
    this.q = '',
    this.page = 1,
    this.limit = 25,
    this.ordem = '-competencia',
  });

  /// Filtros iniciais: competencia do mes corrente.
  factory FiltrosLancamentos.doMes([String? competencia]) =>
      FiltrosLancamentos(competencia: competencia ?? competenciaDe());

  final String? competencia; // YYYY-MM
  final String? de; // YYYY-MM (periodo)
  final String? ate; // YYYY-MM (periodo)
  final int? verba;
  final int? rubrica;
  final Set<String> status;
  final String? tipo;
  final int? fornecedor;
  final int? conta;
  final String? origem;
  final bool semComprovante;
  final String q;
  final int page;
  final int limit;
  final String ordem;

  bool get porPeriodo => de != null || ate != null;

  /// Quantidade de filtros ligados (nao conta busca, ordem nem pagina).
  int get ativos =>
      (competencia != null ? 1 : 0) +
      (de != null ? 1 : 0) +
      (ate != null ? 1 : 0) +
      (verba != null ? 1 : 0) +
      (rubrica != null ? 1 : 0) +
      (status.isNotEmpty ? 1 : 0) +
      (tipo != null ? 1 : 0) +
      (fornecedor != null ? 1 : 0) +
      (conta != null ? 1 : 0) +
      (origem != null ? 1 : 0) +
      (semComprovante ? 1 : 0);

  /// Copia trocando so o que for informado; passe `null` para limpar um campo.
  FiltrosLancamentos copiar({
    Object? competencia = _sem,
    Object? de = _sem,
    Object? ate = _sem,
    Object? verba = _sem,
    Object? rubrica = _sem,
    Set<String>? status,
    Object? tipo = _sem,
    Object? fornecedor = _sem,
    Object? conta = _sem,
    Object? origem = _sem,
    bool? semComprovante,
    String? q,
    int? page,
    int? limit,
    String? ordem,
  }) {
    // Mudou qualquer filtro (nao a pagina): volta para a pagina 1.
    final mudouFiltro =
        competencia != _sem ||
        de != _sem ||
        ate != _sem ||
        verba != _sem ||
        rubrica != _sem ||
        status != null ||
        tipo != _sem ||
        fornecedor != _sem ||
        conta != _sem ||
        origem != _sem ||
        semComprovante != null ||
        q != null ||
        ordem != null;
    return FiltrosLancamentos(
      competencia: identical(competencia, _sem)
          ? this.competencia
          : competencia as String?,
      de: identical(de, _sem) ? this.de : de as String?,
      ate: identical(ate, _sem) ? this.ate : ate as String?,
      verba: identical(verba, _sem) ? this.verba : verba as int?,
      rubrica: identical(rubrica, _sem) ? this.rubrica : rubrica as int?,
      status: status ?? this.status,
      tipo: identical(tipo, _sem) ? this.tipo : tipo as String?,
      fornecedor: identical(fornecedor, _sem)
          ? this.fornecedor
          : fornecedor as int?,
      conta: identical(conta, _sem) ? this.conta : conta as int?,
      origem: identical(origem, _sem) ? this.origem : origem as String?,
      semComprovante: semComprovante ?? this.semComprovante,
      q: q ?? this.q,
      page: page ?? (mudouFiltro ? 1 : this.page),
      limit: limit ?? this.limit,
      ordem: ordem ?? this.ordem,
    );
  }

  /// Escolhe o mes unico (limpa o periodo).
  FiltrosLancamentos comCompetencia(String? c) =>
      copiar(competencia: c, de: null, ate: null);

  /// Troca para periodo (limpa a competencia unica).
  FiltrosLancamentos comPeriodo(String? de, String? ate) =>
      copiar(competencia: null, de: de, ate: ate);

  /// Mantem so busca e ordem.
  FiltrosLancamentos limpos() =>
      FiltrosLancamentos(q: q, ordem: ordem, limit: limit);

  /// Query da API. [paginar] = false para a exportacao.
  Map<String, dynamic> toQuery({bool paginar = true}) {
    final texto = q.trim();
    return {
      if (competencia != null) 'competencia': competencia,
      if (de != null) 'de': de,
      if (ate != null) 'ate': ate,
      if (verba != null) 'verba': verba,
      if (rubrica != null) 'rubrica': rubrica,
      if (status.isNotEmpty) 'status': (status.toList()..sort()).join(','),
      if (tipo != null) 'tipo': tipo,
      if (fornecedor != null) 'fornecedor': fornecedor,
      if (conta != null) 'conta': conta,
      if (origem != null) 'origem': origem,
      if (semComprovante) 'semComprovante': 1,
      if (texto.isNotEmpty) 'q': texto,
      'ordem': ordem,
      if (paginar) 'page': page,
      if (paginar) 'limit': limit,
    };
  }

  @override
  bool operator ==(Object other) =>
      other is FiltrosLancamentos &&
      other.toQuery().toString() == toQuery().toString();

  @override
  int get hashCode => toQuery().toString().hashCode;
}
