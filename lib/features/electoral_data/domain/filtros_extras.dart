/// Filtros adicionais (município, partido, situação) compartilhados entre a
/// lista de candidatos e os indicadores.
class FiltrosExtras {
  final String municipio;
  final String partido;
  final String situacao; // '' ou 'todos' = sem filtro

  const FiltrosExtras({
    this.municipio = '',
    this.partido = '',
    this.situacao = '',
  });

  bool get _situacaoAtiva => situacao.isNotEmpty && situacao != 'todos';

  /// Quantidade de filtros ativos.
  int get ativos =>
      (municipio.isNotEmpty ? 1 : 0) +
      (partido.isNotEmpty ? 1 : 0) +
      (_situacaoAtiva ? 1 : 0);

  FiltrosExtras copyWith({
    String? municipio,
    String? partido,
    String? situacao,
  }) => FiltrosExtras(
    municipio: municipio ?? this.municipio,
    partido: partido ?? this.partido,
    situacao: situacao ?? this.situacao,
  );

  /// Parâmetros de query somente para filtros ativos.
  Map<String, String> toQuery() => {
    if (municipio.isNotEmpty) 'municipio': municipio,
    if (partido.isNotEmpty) 'partido': partido,
    if (_situacaoAtiva) 'situacao': situacao,
  };

  @override
  bool operator ==(Object other) =>
      other is FiltrosExtras &&
      other.municipio == municipio &&
      other.partido == partido &&
      other.situacao == situacao;

  @override
  int get hashCode => Object.hash(municipio, partido, situacao);
}
