/// Montagem pura (sem I/O) das query strings dos endpoints
/// /api/mobile/eleitoral/pdf/*. Valores vazios são omitidos.
library;

Map<String, String> _limpar(Map<String, Object?> bruto) => {
  for (final e in bruto.entries)
    if (e.value != null && e.value.toString().trim().isNotEmpty)
      e.key: e.value.toString().trim(),
};

/// tipo: municipios | bairros | zonas | secoes (secoes exige exatamente 2).
Map<String, String> queryPdfComparativo({
  required String tipo,
  required int ano,
  required String estado,
  required List<String> sequenciais,
  String? municipio,
  String? bairro,
  String? zona,
}) {
  final seqs = sequenciais.where((s) => s.trim().isNotEmpty).toList();
  if (seqs.length < 2 || seqs.length > 4) {
    throw ArgumentError('O comparativo exige de 2 a 4 candidatos');
  }
  if (tipo == 'secoes' && seqs.length != 2) {
    throw ArgumentError('Seção a seção exige exatamente 2 candidatos');
  }
  final usaMunicipio = tipo != 'municipios';
  return _limpar({
    'tipo': tipo,
    'ano': ano,
    'estado': estado,
    'sequenciais': seqs.join(','),
    if (usaMunicipio) 'municipio': municipio,
    if (tipo == 'secoes') 'bairro': bairro,
    if (tipo == 'secoes') 'zona': zona,
  });
}

/// modo: geral | bairro | zona.
Map<String, String> queryPdfHierarquia({
  required String sequencial,
  required int ano,
  required String estado,
  required String municipio,
  String modo = 'geral',
  String? bairro,
  String? zona,
  int? minVotos,
}) => _limpar({
  'sequencial': sequencial,
  'ano': ano,
  'estado': estado,
  'municipio': municipio,
  'modo': modo,
  'bairro': bairro,
  'zona': zona,
  if (minVotos != null && minVotos > 0) 'min_votos': minVotos,
});

Map<String, String> queryPdfRelatorioCandidato({
  required String sequencial,
  required int ano,
  required String estado,
}) => _limpar({'sequencial': sequencial, 'ano': ano, 'estado': estado});

/// escopo: geral | municipio (município só é enviado no escopo municipio).
Map<String, String> queryPdfRelatorioComparativo({
  required String sequencial,
  required int ano,
  required String estado,
  String escopo = 'geral',
  String? municipio,
  int? anoAnterior,
  int? limiteSecoes,
}) => _limpar({
  'sequencial': sequencial,
  'ano': ano,
  'estado': estado,
  'escopo': escopo,
  if (escopo == 'municipio') 'municipio': municipio,
  'ano_anterior': anoAnterior,
  'limite_secoes': limiteSecoes,
});

Map<String, String> queryCandidaturas({
  required String sequencial,
  required int ano,
  int? anoAnterior,
}) => _limpar({
  'sequencial': sequencial,
  'ano': ano,
  'ano_anterior': anoAnterior,
});
